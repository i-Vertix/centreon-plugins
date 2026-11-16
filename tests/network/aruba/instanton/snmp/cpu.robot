*** Settings ***
Documentation       network::aruba::instanton::snmp::plugin

Resource            ${CURDIR}${/}..${/}..${/}..${/}..${/}resources/import.resource

Suite Setup         Ctn Generic Suite Setup
Suite Teardown      Ctn Generic Suite Teardown
Test Timeout        120s


*** Variables ***
${CMD}      ${CENTREON_PLUGINS}
...         --plugin=network::aruba::instanton::snmp::plugin
...         --mode=cpu
...         --hostname=${HOSTNAME}
...         --snmp-port=${SNMPPORT}
...         --snmp-version=${SNMPVERSION}


*** Test Cases ***
Cpu ${tc}
    [Tags]    network    aruba    instanton    snmp
    ${command}    Catenate
    ...    ${CMD}
    ...    --snmp-community=network/aruba/instanton/snmp/instanton-1930
    ...    ${extra_options}

    Ctn Run Command And Check Result As Strings    ${command}    ${expected_result}

    Examples:
    ...    tc
    ...    extra_options
    ...    expected_result
    ...    --
    ...    1
    ...    ${EMPTY}
    ...    OK: CPU average usage: 10.00 % (1s), 19.00 % (1m), 9.00 % (5m) | 'cpu.utilization.1s.percentage'=10.00%;;;0;100 'cpu.utilization.1m.percentage'=19.00%;;;0;100 'cpu.utilization.5m.percentage'=9.00%;;;0;100
    ...    2
    ...    --warning-average-1m=15
    ...    WARNING: CPU average usage: 19.00 % (1m) | 'cpu.utilization.1s.percentage'=10.00%;;;0;100 'cpu.utilization.1m.percentage'=19.00%;0:15;;0;100 'cpu.utilization.5m.percentage'=9.00%;;;0;100
    ...    3
    ...    --critical-average-5m=5
    ...    CRITICAL: CPU average usage: 9.00 % (5m) | 'cpu.utilization.1s.percentage'=10.00%;;;0;100 'cpu.utilization.1m.percentage'=19.00%;;;0;100 'cpu.utilization.5m.percentage'=9.00%;;0:5;0;100

Cpu faults ${tc}
    [Tags]    network    aruba    instanton    snmp
    ${command}    Catenate
    ...    ${CMD}
    ...    --snmp-community=network/aruba/instanton/snmp/instanton-1930-faults
    ...    ${extra_options}

    Ctn Run Command And Check Result As Strings    ${command}    ${expected_result}

    Examples:
    ...    tc
    ...    extra_options
    ...    expected_result
    ...    --
    ...    1
    ...    --warning-average-1m=80 --critical-average-1s=90
    ...    CRITICAL: CPU average usage: 95.00 % (1s), 85.00 % (1m) | 'cpu.utilization.1s.percentage'=95.00%;;0:90;0;100 'cpu.utilization.1m.percentage'=85.00%;0:80;;0;100 'cpu.utilization.5m.percentage'=70.00%;;;0;100
