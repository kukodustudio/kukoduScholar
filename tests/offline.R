library(kukoduScholar)
id <- "0000-0002-1825-0097"
record <- tempfile()
works <- tempfile()
save_json <- function(obj, path) jsonlite::write_json(obj, path, auto_unbox=TRUE)
make_record <- function(groups) {
  save_json(list("orcid-identifier"=list(path=id),
                 "activities-summary"=list(works=list(group=groups))),record)
  get_orcid(id,file=record)
}
empty <- make_record(list())
for (f in list(publications,education,employment,funding,peer_reviews))
  stopifnot(nrow(f(empty))==0)
stopifnot(inherits(try(get_orcid("0000-0002-1825-0098",record),silent=TRUE),"try-error"))
work <- list("put-code"=1,title=list(title=list(value="Urban land")),
             "publication-date"=list(year=list(value="2020")))
ext <- list("external-id-type"="doi","external-id-value"="10.1234/AbC")
p <- make_record(list(list("work-summary"=list(work),
                           "external-ids"=list("external-id"=list(ext)))))
stopifnot(publications(p)$doi=="10.1234/abc")
item <- function(t,d=NULL,y=2020) list(title=t,doi=d,publication_year=y)
save_json(list(results=list(item("X","https://doi.org/10.1234/ABC"),
  item("Urban-land"),item("Urban land",y=2021),item("Urban land","10.1234/d"),
  item("Other"),item(NULL))),works)
a <- compare_openalex(p,file=works)
stopifnot(identical(a$comparison$status,c("doi_match","title_only","year_conflict",
          "doi_conflict","unmatched","unmatched")),nrow(missing_publications(a))==2)
stopifnot(nrow(duplicate_publications(a$comparison))==3)
save_json(list(results=list(),meta=list(count=0)),works)
stopifnot(nrow(compare_openalex(empty,file=works)$comparison)==0)
save_json(list(results=list(),meta=list(count=5)),works)
stopifnot(inherits(try(compare_openalex(p,file=works),silent=TRUE),"try-error"))
unlink(c(record,works))
