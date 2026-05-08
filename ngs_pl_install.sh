OMIT="${OMIT:-}"

if ! [[ "$OMIT" =~ GATK ]]; then
  echo "Installing the latest GATK"
  micromamba -vvv -y install -n ${uMAMBA_ENVNAME} "gatk4>=4.6,<5" -c conda-forge -c bioconda
fi

echo ${PLATFORM}
if [[ "${PLATFORM}" == "osx" ]]; then
    ENV_FILE="ngs_pl_env_mac.yaml"
else
    ENV_FILE="ngs_pl_env.yaml"
fi

echo "Installing other dependencies with micromamba using ${ENV_FILE}"
micromamba -vvv -y install -n ${uMAMBA_ENVNAME} -f $(dirname "$0")/${ENV_FILE}


echo "Installing Clair3 as ngs-pl-clair3 sub-environment"
micromamba -vvv create -y -n ${uMAMBA_ENVNAME}-clair3 clair3 -c conda-forge -c bioconda