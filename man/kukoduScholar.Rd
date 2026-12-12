\name{kukoduScholar}
\alias{kukoduScholar}
\alias{get_orcid}
\alias{publications}
\alias{education}
\alias{employment}
\alias{funding}
\alias{peer_reviews}
\alias{compare_openalex}
\alias{missing_publications}
\alias{duplicate_publications}
\title{Audit public ORCID records against OpenAlex}
\description{Read a public ORCID profile and identify works that need manual review.}
\usage{
get_orcid(id, file = NULL)
publications(profile)
education(profile)
employment(profile)
funding(profile)
peer_reviews(profile)
compare_openalex(profile, api_key = Sys.getenv("OPENALEX_API_KEY"), file = NULL)
missing_publications(audit)
duplicate_publications(x)
}
\arguments{
\item{id}{Hyphenated ORCID identifier or ORCID URL, with a valid checksum.}
\item{file}{Optional local ORCID v3 record JSON or complete OpenAlex works
JSON for the selected author. Supply the correct author snapshot yourself
when using offline mode. The file replaces network requests.}
\item{profile}{Object returned by \code{get_orcid}.}
\item{api_key}{Optional OpenAlex API key. API limits may apply.}
\item{audit}{Object returned by \code{compare_openalex}.}
\item{x}{Profile or data frame with character columns title and doi.}
}
\details{ORCID summaries use the first entry in each group. Reviews use
individual peer-review groups. DOI matching ignores prefixes and case.
Titles are lowercased with punctuation and whitespace collapsed. Title-only
matches, ambiguous matches and conflicting identifiers require inspection.
The algorithm does not infer authorship or write to either service.}
\value{A kukodu_profile, a kukodu_audit (orcid_id, orcid, comparison),
or a data frame for each extractor. Missing works are unmatched candidates
only. Duplicate detection returns all affected rows with logical flags.}
\examples{
d <- data.frame(title = c("Urban land", "Urban land!"),
                doi = c(NA_character_, NA_character_))
duplicate_publications(d)
\dontrun{
p <- get_orcid("0000-0002-1825-0097")
publications(p)
a <- compare_openalex(p)
missing_publications(a)
}
}
