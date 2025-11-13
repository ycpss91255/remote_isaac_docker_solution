#!/usr/bin/env bash

FILE_PATH="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

function create_dep_folder() {
    # create necessary directories for isaac sim
    local -ar dirs=(
        "isaac-sim/cache/main/ov"
        "isaac-sim/cache/main/warp"
        "isaac-sim/cache/computecache"
        "isaac-sim/config"
        "isaac-sim/data/documents"
        "isaac-sim/data/Kit"
        "isaac-sim/logs"
        "isaac-sim/pkg"
    )

    for dir in "${dirs[@]}"; do
        mkdir -p "${FILE_PATH}/${dir}"
    done

    # changing ownership to match the user inside the container
    local -r target="${FILE_PATH}/isaac-sim"
    local -r actual_uid=$(stat -c "%u" "${target}")
    local -r actual_gid=$(stat -c "%g" "${target}")

    if [[ "${actual_uid}" -ne 1234 || "${actual_gid}" -ne 1234 ]]; then
        printf "Changing ownership of %s from %s:%s to 1234:1234\n" "${target}" "${actual_uid}" "${actual_gid}"
        sudo chown -R 1234:1234 "${FILE_PATH}/isaac-sim"
    fi
}

function docker_run() {
    local -r PUBLIC_IP="$(hostname -I | awk '{print $1}')"
    # local -r PUBLIC_IP="10.2.23.83"

    docker run --rm \
        -it \
        --gpus all \
        --network=host \
        -e "ACCEPT_EULA=Y" \
        -e "PRIVACY_CONSENT=Y" \
        -v "${FILE_PATH}/isaac-sim/cache/main":"/isaac-sim/.cache:rw" \
        -v "${FILE_PATH}/isaac-sim/cache/computecache":"/isaac-sim/.nv/ComputeCache:rw" \
        -v "${FILE_PATH}/isaac-sim/logs":"/isaac-sim/.nvidia-omniverse/logs:rw" \
        -v "${FILE_PATH}/isaac-sim/config":"/isaac-sim/.nvidia-omniverse/config:rw" \
        -v "${FILE_PATH}/isaac-sim/data":"/isaac-sim/.local/share/ov/data:rw" \
        -v "${FILE_PATH}/isaac-sim/pkg":"/isaac-sim/.local/share/ov/pkg:rw" \
        -u "1234":"1234" \
        --name "isaac-sim" \
        "nvcr.io/nvidia/isaac-sim:5.1.0" \
            ./runheadless.sh \
                --verbose \
                --no-window \
                --/app/livestream/publicEndpointAddress="${PUBLIC_IP}" \
                --/app/livestream/port=49100
}

create_dep_folder
docker_run
