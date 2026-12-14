#!/usr/bin/env bash
. "${LIB_DIR}/dnf.sh"

set ${CI:+-x} -euo pipefail

_convert_copr_id () {
    assert_argument_count 2 "$@" || { error 'Input and output variables required to convert Copr repository ID.' ; return 1 ; }

    local -n copr_ref="$1"
    local -n copr_id_ref="$2"

    copr_id_ref="copr:copr.fedorainfracloud.org:${copr_ref//[!0-9a-zA-Z.-]/:}"
}

_get_copr_repo () {
    assert_single_argument "$@" || { error 'Single argument required for Copr repository setup.' ; return 1 ; }

    local copr ;  copr="$1"  ; readonly copr

    dnf5 -y copr enable \
        "${copr}" || return

    local copr_id ;  _convert_copr_id "copr" "copr_id" || return  \
    && readonly copr_id

    dnf::disable_repo "${copr_id}" || return
}

_copr_install () {
    assert_multiple_arguments "$@" || { error 'Multiple arguments required for Copr installation.' ; return 1 ; }

    local -a dnf_opts ; local opts_consumed
    dnf::parse_opts "dnf_opts" "opts_consumed" "$@" || return  \
    && readonly dnf_opts opts_consumed
    shift "${opts_consumed}"

    local -a reconstructed_opts
    dnf::passthrough_opts "dnf_opts" "reconstructed_opts" || return  \
    && readonly reconstructed_opts

    assert_multiple_arguments "$@" || { error 'Copr repository and package(s) required for installation.' ; return 1 ; }

    local copr ;  copr="$1"  && readonly copr
    shift
    local -a packages ;  packages=( "$@" )  && readonly packages

    _get_copr_repo "${copr}" || return

    local copr_id ;  _convert_copr_id "copr" "copr_id" || return  \
    && readonly copr_id

    echo "Installing packages from Copr ${copr}…" && \
    dnf::external_install \
        "${reconstructed_opts[@]}" \
        "${copr_id}" \
        "${packages[@]}" \
    && echo "Successfully installed packages from ${copr}." || return
}

main () {
    # Disable upstream Fedora repositories to prevent partial Plasma upgrades.
    _copr_install \
        -o "--disablerepo=fedora,updates,updates-archive" \
        "scujas/plasma-applet-appgrid" \
        "plasma-applet-appgrid" || return

    _copr_install \
        -o "--disablerepo=fedora,updates,updates-archive" \
        "infinality/kwin-effects-better-blur-dx" \
        "kwin-effects-better-blur-dx" || return
}

main
