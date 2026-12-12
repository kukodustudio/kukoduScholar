title_key <- function(x) {
  y <- trimws(gsub("[[:punct:][:space:]]+", " ", tolower(x)))
  y[!nzchar(y)] <- NA_character_
  y
}

oa_data <- function(id, api_key, file) {
  if (!is.null(file)) {
    x <- read_record(NULL,file)
    if (is.null(x$results) || isTRUE(x$meta$count > length(x$results)))
      stop("Provide a complete OpenAlex works snapshot.")
    return(x$results)
  }
  token <- if (nzchar(api_key)) paste0("api_key=",utils::URLencode(api_key, reserved=TRUE)) else ""
  base <- "https://api.openalex.org/"
  author <- read_record(paste0(base,"authors/https://orcid.org/",id,
                               if (nzchar(token)) paste0("?",token) else ""))
  aid <- sub("^https://openalex.org/","",one(author$id))
  if (!grepl("^A[0-9]+$",aid) || !identical(sub("^https?://orcid.org/","",one(author$orcid)),id))
    stop("No verified OpenAlex author for this ORCID.")
  out <- list()
  offset <- 1L
  repeat {
    u <- paste0(base,"works?filter=author.id:",aid,
                "&per_page=200&select=id,title,doi,publication_year",
                if (offset>1L) paste0("&page=",offset) else "",
                if (nzchar(token)) paste0("&",token) else "")
    x <- read_record(u)
    if (is.null(x$results) || is.null(x$meta$count)) stop("Unexpected works response.")
    out <- c(out,x$results)
    if (length(out)>=x$meta$count) break
    if (!length(x$results) || offset>=100L) stop("Incomplete OpenAlex results.")
    offset <- offset + 1L
  }
  if (anyDuplicated(vapply(out,function(i) one(i$id),character(1))))
    stop("OpenAlex pagination returned repeated IDs. Retry later.")
  out
}

compare_openalex <- function(profile, api_key = Sys.getenv("OPENALEX_API_KEY"), file = NULL) {
  p <- publications(profile)
  w <- rows(oa_data(profile$id, api_key, file), function(x)
    data.frame(openalex_id=one(x$id), title=one(x$title),
               year=as.integer(one(x$publication_year)), doi=norm_doi(one(x$doi))))
  ids <- strsplit(p$all_dois,"|",fixed=TRUE)
  keys <- title_key(p$title)
  w$status <- rep("unmatched", nrow(w))
  w$orcid_put_code <- rep(NA_character_, nrow(w))
  for (i in seq_len(nrow(w))) {
    d <- w$doi[i]
    hit <- which(vapply(ids,function(s) d %in% s,logical(1)))
    if (length(hit)) {
      w$status[i] <- if (length(hit)==1L) "doi_match" else "multiple_doi"
    } else {
      hit <- which(keys == title_key(w$title[i]))
      if (!length(hit)) next
      w$status[i] <- if (length(hit)>1L) "multiple_titles" else
        if (!is.na(d) && !is.na(p$doi[hit])) "doi_conflict" else
        if (isTRUE(p$year[hit] != w$year[i])) "year_conflict" else "title_only"
    }
    w$orcid_put_code[i] <- paste(p$put_code[hit],collapse=",")
  }
  structure(list(orcid_id=profile$id, orcid=p, comparison=w), class="kukodu_audit")
}

print.kukodu_audit <- function(x, ...) {
  cat(x$orcid_id, "| ORCID:", nrow(x$orcid), "| OpenAlex:",nrow(x$comparison),"\n")
  print(table(x$comparison$status))
  invisible(x)
}

missing_publications <- function(audit) {
  subset_rows <- audit$comparison$status == "unmatched"
  audit$comparison[subset_rows,,drop=FALSE]
}

duplicate_publications <- function(x) {
  p <- if (inherits(x,"kukodu_profile")) publications(x) else x
  stopifnot(is.data.frame(p), all(c("doi","title") %in% names(p)))
  repeated <- function(v) !is.na(v) & (duplicated(v) | duplicated(v,fromLast=TRUE))
  d <- norm_doi(p$doi)
  p$duplicate_doi <- repeated(d)
  if ("all_dois" %in% names(p)) {
    ids <- strsplit(p$all_dois,"|",fixed=TRUE)
    flat <- unlist(ids)
    overlap <- flat[repeated(flat)]
    p$duplicate_doi <- p$duplicate_doi | vapply(ids,function(y) any(y %in% overlap),logical(1))
  }
  p$duplicate_title <- repeated(title_key(p$title))
  p[p$duplicate_doi | p$duplicate_title,,drop=FALSE]
}
