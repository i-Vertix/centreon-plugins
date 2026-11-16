*** Settings ***
Documentation       network::aruba::instanton::snmp::plugin

Resource            ${CURDIR}${/}..${/}..${/}..${/}..${/}resources/import.resource

Suite Setup         Ctn Generic Suite Setup
Suite Teardown      Ctn Generic Suite Teardown
Test Timeout        120s


*** Variables ***
${CMD}      ${CENTREON_PLUGINS}
...         --plugin=network::aruba::instanton::snmp::plugin
...         --hostname=${HOSTNAME}
...         --snmp-port=${SNMPPORT}
...         --snmp-version=${SNMPVERSION}
...         --snmp-community=network/aruba/instanton/snmp/instanton-1930


*** Test Cases ***
Standard modes ${tc}
    [Tags]    network    aruba    instanton    snmp
    ${command}    Catenate
    ...    ${CMD}
    ...    ${extra_options}

    Ctn Run Command And Check Result As Strings    ${command}    ${expected_result}

    Examples:
    ...    tc
    ...    extra_options
    ...    expected_result
    ...    --
    ...    1
    ...    --mode=uptime
    ...    OK: System uptime is: 113d 14h 30m 27s | 'system.uptime.seconds'=9815427.00s;;;0;
    ...    2
    ...    --mode=spanning-tree
    ...    OK: All spanning trees are ok
    ...    3
    ...    --mode=interfaces --interface=1 --add-status --statefile-dir=/dev/shm/
    ...    OK: Interface '1' Status : up (admin: up)
