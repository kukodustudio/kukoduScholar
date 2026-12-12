# Public data only. Never include URLs containing API keys in error messages.
read_record <- function(url, file = NULL) {
  if (is.null(file)) {
    file <- tempfile()
    on.exit(unlink(file))
    status <- tryCatch(suppressWarnings(utils::download.file(
      url, file, method = "libcurl", mode = "wb", quiet = TRUE,
      headers = c(Accept = "application/json", "User-Agent" = "kukoduScholar/0.1.0")
    )), error = function(e) 1L)
    if (status != 0L) stop("Request failed. Check network, identifier, API key or quota.")
  }
  if (!file.exists(file)) stop("Snapshot not found.")
  jsonlite::read_json(file, simplifyVector = FALSE)
}

one <- function(x) if (!length(x)) NA_character_ else as.character(x[[1L]])
year_of <- function(x) as.integer(one(x$year$value))
rows <- function(items, fun) {
  if (!length(items)) return(fun(list())[0, , drop = FALSE])
  do.call(rbind, lapply(items, fun))
}
flatten <- function(groups, key) unlist(lapply(groups, "[[", key), recursive = FALSE)
check_id <- function(id) {
  stopifnot(is.character(id), length(id) == 1, !is.na(id))
  id <- sub("^https?://orcid\\.org/", "", trimws(id))
  if (!grepl("^[0-9]{4}-[0-9]{4}-[0-9]{4}-[0-9]{3}[0-9X]$", id))
    stop("Invalid ORCID format.")
  digits <- strsplit(gsub("-", "", id), "")[[1]]
  total <- Reduce(function(x,y) (x+y)*2, as.integer(digits[1:15]), init = 0)
  if (digits[16] != c(0:9,"X")[(12-total%%11)%%11+1]) stop("Invalid ORCID checksum.")
  id
}

get_orcid <- function(id, file = NULL) {
  id <- check_id(id)
  x <- read_record(paste0("https://pub.orcid.org/v3.0/", id, "/record"), file)
  a <- x[["activities-summary"]]
  if (!identical(x[["orcid-identifier"]]$path, id) || is.null(a))
    stop("Unexpected ORCID record or identifier mismatch.")
  n <- x$person$name
  name <- one(n[["credit-name"]]$value)
  if (is.na(name)) name <- paste(c(n[["given-names"]]$value,n[["family-name"]]$value), collapse=" ")
  structure(list(id=id, name=name, activities=a), class="kukodu_profile")
}

print.kukodu_profile <- function(x, ...) {
  cat(x$name, " | ", x$id, "\n", nrow(publications(x)), " public work groups\n", sep="")
  invisible(x)
}

norm_doi <- function(x) {
  x <- sub("^(https?://(dx\\.)?doi\\.org/|doi:\\s*)", "", tolower(trimws(x)))
  x[!grepl("^10\\.[0-9]{4,9}/[^[:space:]]+$", x)] <- NA_character_
  x
}

publications <- function(profile) {
  rows(profile$activities$works$group, function(g) {
    s <- g[["work-summary"]][[1]]
    ids <- c(g[["external-ids"]][["external-id"]], s[["external-ids"]][["external-id"]])
    d <- vapply(ids, function(i) {
      if (identical(i[["external-id-type"]],"doi") &&
          !isTRUE(i[["external-id-relationship"]] %in% c("part-of","funded-by")))
        one(i[["external-id-value"]]) else NA_character_
    }, character(1))
    d <- unique(stats::na.omit(norm_doi(d)))
    data.frame(put_code=one(s[["put-code"]]), title=one(s$title$title$value),
               year=year_of(s[["publication-date"]]), type=one(s$type),
               doi=one(d), all_dois=paste(d,collapse="|"))
  })
}

affiliations <- function(profile, key) {
  groups <- profile$activities[[paste0(key,"s")]][["affiliation-group"]]
  rows(flatten(groups,"summaries"), function(item) {
    s <- item[[paste0(key,"-summary")]]
    data.frame(organization=one(s$organization$name), role=one(s[["role-title"]]),
               start=year_of(s[["start-date"]]), end=year_of(s[["end-date"]]))
  })
}
education <- function(profile) affiliations(profile,"education")
employment <- function(profile) affiliations(profile,"employment")
funding <- function(profile) {
  rows(profile$activities$fundings$group, function(g) {
    s <- g[["funding-summary"]][[1]]
    data.frame(title=one(s$title$title$value), funder=one(s$organization$name),
               start=year_of(s[["start-date"]]), end=year_of(s[["end-date"]]))
  })
}
peer_reviews <- function(profile) {
  groups <- flatten(profile$activities[["peer-reviews"]]$group,"peer-review-group")
  rows(groups, function(g) {
    s <- g[["peer-review-summary"]][[1]]
    data.frame(group=one(s[["review-group-id"]]), role=one(s[["reviewer-role"]]),
               year=year_of(s[["completion-date"]]))
  })
}
