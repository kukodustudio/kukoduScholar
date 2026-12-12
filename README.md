# kukoduScholar

**KUKODU Studio · R package · 0.1.0**

Audit a public ORCID record against the works attributed to its author in OpenAlex. The package reads records and leaves both profiles unchanged.

## Installation

Use R 4.1 or later. To install the development version from GitHub, run the following commands in R or RStudio.

```r
install.packages("remotes")
remotes::install_github("kukodustudio/kukoduScholar", upgrade = "never")
library(kukoduScholar)
```

If you already have a source archive built with `R CMD build`, run the following commands and select the `.tar.gz` file when prompted.

```r
install.packages("jsonlite")
install.packages(file.choose(), repos = NULL, type = "source")
library(kukoduScholar)
```

To install from a local clone, install `jsonlite` first, then run `R CMD INSTALL .` in the repository root.

## Run your first audit

Enter your ORCID iD when prompted. The last line saves the comparison to `audit.csv` in your working directory.

```r
library(kukoduScholar)
id <- readline("ORCID iD: ")
me <- get_orcid(id)
print(me)
works <- publications(me)
education(me)
employment(me)
funding(me)
peer_reviews(me)

audit <- compare_openalex(me)
print(audit)
missing_publications(audit)
duplicate_publications(me)
duplicate_publications(audit$comparison)
write.csv(audit$comparison, "audit.csv", row.names = FALSE, na = "")
```

## Interpret the results

Each row in `audit$comparison` represents one OpenAlex work. The `orcid_put_code` column lists the identifiers of any matching ORCID entries.

| Status | Meaning |
|---|---|
| `doi_match` | The DOI matches one ORCID work group. |
| `title_only` | The titles match after normalization. At least one record lacks a usable DOI. |
| `year_conflict` | The titles match, but the publication years differ. No DOI confirms the match. |
| `doi_conflict` | The titles match, but the DOIs differ. Check whether the records describe different versions. |
| `multiple_titles` | Several ORCID work groups share the normalized title. |
| `multiple_doi` | Several ORCID work groups share the DOI. |
| `unmatched` | Neither the DOI nor the normalized title matched an ORCID work group. |

`missing_publications()` returns only `unmatched` records. Verify authorship and check for translated titles or spelling variants before adding a work to ORCID.

`duplicate_publications()` flags records within one source that share a DOI or normalized title. It keeps every flagged row for review.

`publications()` uses the first summary in each ORCID work group and retains the ORCID work type. `peer_reviews()` returns one row per individual review group.

## Reproducibility

Use `get_orcid(id, file = "record.json")` with a public ORCID v3 record. Pass a complete OpenAlex works response for the same author to `compare_openalex(me, file = "works.json")`. Offline mode trusts the author selection of the works file. In live mode the author lookup must return the requested ORCID. The optional environment variable `OPENALEX_API_KEY` is read at runtime. Keep credentials and personal exports outside Git.

Run `R CMD build kukoduScholar` from the parent directory, then `R CMD check --no-manual kukoduScholar_0.1.0.tar.gz`. Tests use synthetic records without network access.

[ORCID](https://pub.orcid.org/) · [OpenAlex](https://developers.openalex.org/)
