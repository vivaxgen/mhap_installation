#!/usr/bin/bash

# installation script for vivaxgen MicroHaps pipeline [https://github.com/vivaxgen/MicroHaps]

# optional variable:
# - BASEDIR
# - OMIT

set -eu

export CURDIR="$(dirname "$(realpath "$0")")"

# run the base.sh
# Detect the shell from which the script was called
parent=$(ps -o comm $PPID |tail -1)
parent=${parent#-}  # remove the leading dash that login shells have
case "$parent" in
  # shells supported by `micromamba shell init`
  bash|fish|xonsh|zsh)
    shell=$parent
    ;;
  *)
    # use the login shell (basename of $SHELL) as a fallback
    shell=${SHELL##*/}
    ;;
esac

# Parsing arguments
if [ -t 0 ] && [ -z "${BASEDIR:-}" ]; then
  printf "Pipeline base directory? [./vvg-MicroHaps] "
  read BASEDIR
fi

# default value
export BASEDIR="${BASEDIR:-./vvg-MicroHaps}"

OMIT="${OMIT:-}"
export uMAMBA_ENVNAME='muhaps'
BINDIR="${BASEDIR}/bin"
uMAMBA_DIR="${BASEDIR}/opt/umamba"

PYVER="${PYVER:-3.12}"


#############################
## Micromamba installation
#############################
mkdir -p "${BINDIR}"

# Computing artifact location
case "$(uname)" in
  Linux)
    PLATFORM="linux" ;;
  Darwin)
    PLATFORM="osx" ;;
  *NT*)
    PLATFORM="win" ;;
esac

ARCH="$(uname -m)"
case "$ARCH" in
  aarch64|ppc64le|arm64)
      ;;  # pass
  *)
    ARCH="64" ;;
esac

case "$PLATFORM-$ARCH" in
  linux-aarch64|linux-ppc64le|linux-64|osx-arm64|osx-64|win-64)
      ;;  # pass
  *)
    echo "Failed to detect your OS" >&2
    exit 1
    ;;
esac

if [ "${VERSION:-}" = "" ]; then
  RELEASE_URL="https://github.com/mamba-org/micromamba-releases/releases/latest/download/micromamba-${PLATFORM}-${ARCH}"
else
  RELEASE_URL="https://github.com/mamba-org/micromamba-releases/releases/download/${VERSION}/micromamba-${PLATFORM}-${ARCH}"
fi

# Downloading artifact
echo "Downloading and installing micromamba..."
mkdir -p "${BINDIR}"
if hash curl >/dev/null 2>&1; then
  if [ -n "${CURL_OPTS:-}" ]; then
    eval "curl ${CURL_OPTS} \"${RELEASE_URL}\" -o \"${BINDIR}/micromamba\" -fsSL --compressed"
  else
    curl "${RELEASE_URL}" -o "${BINDIR}/micromamba" -fsSL --compressed
  fi
elif hash wget >/dev/null 2>&1; then
  if [ -n "${WGET_OPTS:-}" ]; then
    eval "wget ${WGET_OPTS} -qO \"${BINDIR}/micromamba\" \"${RELEASE_URL}\""
  else
    wget -qO "${BINDIR}/micromamba" "${RELEASE_URL}"
  fi
else
  echo "Neither curl nor wget was found" >&2
  exit 1
fi
chmod +x "${BINDIR}/micromamba"


# this is specific for vivaxGEN vvg-box utility

echo "Setting up base directory structure at ${BASEDIR}"

export OPT_DIR="${BASEDIR}/opt"
export APPTAINER_DIR="${BASEDIR}/opt/apptainer"
export ENVS_DIR="${BASEDIR}/envs"
export ETC_DIR="${BASEDIR}/etc"
export BASHRC_DIR="${ETC_DIR}/bashrc.d"
export SNAKEMAKEPROFILE_DIR="${ETC_DIR}/snakemake-profiles"

mkdir "${OPT_DIR}"
mkdir "${APPTAINER_DIR}"
mkdir "${ENVS_DIR}"
mkdir "${ETC_DIR}"
mkdir "${BASHRC_DIR}"
mkdir "${SNAKEMAKEPROFILE_DIR}"

# save installation environment variables
# other installation scripts can append this file

vars_to_save=(PYVER EXCLUDE INCLUDE OMIT)

# Loop through and save them safely while `set -u` is enabled
for var in "${vars_to_save[@]}"; do
  # Use indirect expansion with a default so unset variables expand to empty
  echo "$var='${!var:-}'" >> "${ETC_DIR}/inst-envvars"
done

# check if we are provided with MAMBA_ROOT_PREFIX
if [[ -z ${MAMBA_ROOT_PREFIX:-} ]]; then
  export MAMBA_ROOT_PREFIX="${uMAMBA_DIR}"
else
  echo "Using provided MAMBA_ROOT_PREFIX=${MAMBA_ROOT_PREFIX}"
fi

eval "$("${BINDIR}"/micromamba shell hook -s posix)"

echo "Creating ${uMAMBA_ENVNAME} environment"
micromamba -y create -n "${uMAMBA_ENVNAME}"

echo "Activating micromamba base environment"
micromamba activate "${uMAMBA_ENVNAME}"

if ! [ -x "$(command -v git)" ]; then
  echo "Installing git"
  micromamba -y install "git>=2.49,<3" -c conda-forge
fi

#############################
## Git clones
#############################

# install vvg-box repo as early as possible, so that we can use its helper functions in subsequent installation scripts
echo "Cloning vivaxGEN vvg-box repository"
# VVG_URLREPO can be set to a custom repository URL, for example to install from a fork or a specific branch
VVG_URLREPO="${VVG_URLREPO:-https://github.com/vivaxgen/vvg-box.git}"
git clone --depth 1 "${VVG_URLREPO}" "${ENVS_DIR}"/vvg-box

echo "Cloning vivaxGEN ngs-pipeline"
# add --branch dev for dev
NGSPL_URLREPO="${NGSPL_URLREPO:-https://github.com/vivaxgen/ngs-pipeline.git}"
git clone --depth 1 "${NGSPL_URLREPO}" "${ENVS_DIR}"/ngs-pipeline

echo Cloning vivaxGEN MicroHaps pipeline
MHAPS_URLREPO="${MHAPS_URLREPO:-https://github.com/vivaxgen/MicroHaps.git}"
git clone --depth 1 "${MHAPS_URLREPO}" ${ENVS_DIR}/MicroHaps


curl -LO https://raw.githubusercontent.com/vivaxgen/mhap_installation/refs/heads/main/vvgbox_env_install.sh
curl -LO https://raw.githubusercontent.com/vivaxgen/mhap_installation/refs/heads/main/ngs_pl_install.sh
curl -LO https://raw.githubusercontent.com/vivaxgen/mhap_installation/refs/heads/main/mhap_install.sh
        
curl -LO https://raw.githubusercontent.com/vivaxgen/mhap_installation/refs/heads/main/mhap_dada2.yaml
curl -LO https://raw.githubusercontent.com/vivaxgen/mhap_installation/refs/heads/main/mhap_env.yaml
curl -LO https://raw.githubusercontent.com/vivaxgen/mhap_installation/refs/heads/main/ngs_pl_env.yaml
curl -LO https://raw.githubusercontent.com/vivaxgen/mhap_installation/refs/heads/main/ngs_pl_env.yaml



#############################
## ENVIRONMENTS
#############################
ln -sr "${ENVS_DIR}"/vvg-box/etc/bashrc "${ETC_DIR}"/bashrc
# source the helper functions for use in this script
source "${ENVS_DIR}"/vvg-box/etc/functions

ln -sr ${ENVS_DIR}/ngs-pipeline/etc/bashrc.d/10-ngs-pipeline ${BASHRC_DIR}/
ln -sr ${ENVS_DIR}/ngs-pipeline/etc/bashrc.d/95-prompt-history ${BASHRC_DIR}/

ln -sr ${ENVS_DIR}/MicroHaps/etc/bashrc.d/50-microhaps ${BASHRC_DIR}/

source ${CURDIR}/vvgbox_env_install.sh
echo "vvg-box" >> "${ETC_DIR}"/installed-repo.txt

# prepare activation file
echo "Preparing activation source file"
${ENVS_DIR}/vvg-box/bin/generate-activation-script.py

# re-source activation script
echo "Resourcing vvg-box environment"
export VVG_BASEDIR=${BASEDIR}
__IN_VVG_INSTALLATION__=1
source ${VVG_BASEDIR}/etc/bashrc

# all the following run under active vvg-box environment
${VVGBIN}/generate-executable-links.py
${VVGBIN}/link-resource-files.sh ${ENVS_DIR}/vvg-box/etc/bashrc.d

# check if we are provided with SPECDIR
if [[ -z ${SPECDIR:-} ]]; then
  echo "Using default packages"
else
  echo "Using specification directory ${SPECDIR} to install packages"
  ${VVGBIN}/install-from-specdir.py
fi

echo "Detecting job/batch scheduler"
${ENVS_DIR}/vvg-box/bin/set-snakemake-profile.py

source ${CURDIR}/ngs_pl_install.sh 
echo "ngs-pipeline" >> "${ETC_DIR}"/installed-repo.txt

source ${CURDIR}/mhap_install.sh 
echo "MicroHaps" >> "${ETC_DIR}"/installed-repo.txt

reload_vvg_profiles
echo "Initialize enviroment"
ngs-pl initialize --panel pvvvg-mhap --target wgs
ngs-pl initialize --panel pf-m4h --target wgs
ngs-pl initialize --panel pfspotmal-mhap --target wgs
