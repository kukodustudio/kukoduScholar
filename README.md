# kukoduScholar

**KUKODU Studio · R package · 0.1.0**

Audit a public ORCID record against the works attributed to its author in OpenAlex. The package reads records and leaves both profiles unchanged.

## Instalasi

Gunakan R 4.1 atau lebih baru. Untuk memasang versi pengembangan dari GitHub, jalankan di R atau RStudio.

```r
install.packages("remotes")
remotes::install_github("kukodustudio/kukoduScholar", upgrade = "never")
library(kukoduScholar)
```

Jika sudah memiliki arsip sumber hasil R CMD build, gunakan cara berikut.

```r
install.packages("jsonlite")
install.packages(file.choose(), repos = NULL, type = "source")
library(kukoduScholar)
```

Pilih arsip dengan ekstensi `.tar.gz`. Untuk memasang dari salinan lokal repository, jalankan `R CMD INSTALL .` dari direktori proyek setelah memasang jsonlite.

## Audit pertama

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

## Membaca hasil

Setiap baris perbandingan berasal dari OpenAlex. Kolom orcid_put_code mengarah ke entri ORCID yang cocok, bila tersedia.

| Status | Arti |
|---|---|
| doi_match | DOI cocok dengan satu kelompok karya ORCID. |
| title_only | Judul cocok setelah normalisasi. Minimal satu DOI tidak tersedia. |
| year_conflict | Judul cocok, tetapi tahun berbeda dan DOI tidak dapat mengonfirmasi. |
| doi_conflict | Judul cocok, tetapi kedua DOI berbeda. Periksa versi karya. |
| multiple_titles / multiple_doi | Ada beberapa kandidat di ORCID. |
| unmatched | DOI dan judul belum menemukan pasangan. Periksa identitas penulis sebelum memperbarui profil. |

`missing_publications()` hanya mengembalikan unmatched. Judul terjemahan dan variasi ejaan dapat terlewat. `duplicate_publications()` menandai semua baris yang berbagi DOI atau judul dalam satu sumber. Tidak ada penghapusan otomatis. Klasifikasi jenis karya mengikuti ORCID. Satu kelompok karya memakai ringkasan pertama. Peer review dihitung per kelompok ulasan individual.

## Reproducibility

Use `get_orcid(id, file = "record.json")` with a public ORCID v3 record. Pass a complete OpenAlex works response for the same author to `compare_openalex(me, file = "works.json")`. Offline mode trusts the author selection of the works file. In live mode the author lookup must return the requested ORCID. The optional environment variable `OPENALEX_API_KEY` is read at runtime. Keep credentials and personal exports outside Git.

Run `R CMD build kukoduScholar` from the parent directory, then `R CMD check --no-manual kukoduScholar_0.1.0.tar.gz`. Tests use synthetic records without network access.

[ORCID](https://pub.orcid.org/) · [OpenAlex](https://developers.openalex.org/)
