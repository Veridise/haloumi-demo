#!/bin/bash 

set -e

sha3_repo_dir=sha3-circuit
sha3_repo=https://github.com/alexandroszacharakis8/$sha3_repo_dir
sha3_rev=1001480298d9eb61ea3b62447802ef2b7404f388
haloumi_rev=ad60af5522eeea0cb262e81db538fbeaa240e691
skel=$(realpath envrc.skel)

if ! [ -f sha3-circuit.patch ] ; then 
  echo Patch file is missing!
  exit 1
fi

if [ -e "$sha3_repo_dir" ] && ! git -C "$sha3_repo_dir" apply --reverse --check "$(realpath sha3-circuit.patch)"; then
  echo "Existing $sha3_repo_dir does not have this patch. Move it aside and rerun prepare.sh." >&2
  exit 1
fi

echo Installing cargo-haloumi from Midnight 0.9 integration PR...
cargo install --git https://github.com/project-llzk/haloumi.git --rev "$haloumi_rev" cargo-haloumi --locked

if ! [ -e $sha3_repo_dir ] ; then 
  echo Cloning circuit repository...
  git clone $sha3_repo
  pushd $sha3_repo_dir
  git checkout "$sha3_rev"
  echo Applying patch
  git apply ../sha3-circuit.patch

  echo Adding .envrc file 
  cp $skel .envrc
  echo Allowing environment
  direnv allow

  popd 
fi


echo =====================================================================
echo Environment ready for the demo.
echo =====================================================================
