echo "Installing other dependencies with micromamba"
micromamba -vvv -y install -n ${uMAMBA_ENVNAME} -f $(dirname "$0")/mhap_env.yaml
micromamba -vvv -y install -n ${uMAMBA_ENVNAME} -f $(dirname "$0")/mhap_dada2.yaml

echo "Installing additional R packages"

micromamba -y remove -n ${uMAMBA_ENVNAME} --no-prune-deps bioconductor-dada2
micromamba run -n ${uMAMBA_ENVNAME} Rscript -e 'if (!require("BiocManager", quietly = TRUE)){install.packages("BiocManager", repos = "https://cloud.r-project.org")}; BiocManager::install(version = "3.20", ask= FALSE, force=TRUE); BiocManager::install(c("dada2", "limma"));  if (!require("dcifer", quietly = TRUE)){ install.packages("dcifer", repos = "https://cloud.r-project.org")}; if (!require("moire", quietly = TRUE)){install.packages("moire", repos = c("https://eppicenter.r-universe.dev", "https://cloud.r-project.org"))}'