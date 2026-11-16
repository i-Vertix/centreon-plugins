*** Settings ***
Documentation       network::aruba::instanton::snmp::plugin

Resource            ${CURDIR}${/}..${/}..${/}..${/}..${/}resources/import.resource

Suite Setup         Ctn Generic Suite Setup
Suite Teardown      Ctn Generic Suite Teardown
Test Timeout        120s


*** Variables ***
${CMD}      ${CENTREON_PLUGINS}
...         --plugin=network::aruba::instanton::snmp::plugin
...         --mode=interfaces
...         --hostname=${HOSTNAME}
...         --snmp-port=${SNMPPORT}
...         --snmp-version=${SNMPVERSION}
...         --statefile-dir=/dev/shm/


*** Test Cases ***
Interfaces ${tc}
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
    ...    --interface=1 --add-poe
    ...    OK: Interface '1' Status : up (admin: up), PoE Status : searching, PoE Power : 0 mW | '1#interface.poe.power.actual.milliwatt'=0mW;;;0;15400
    ...    2
    ...    --interface='^(1|49)$' --regex-id --add-poe
    ...    OK: All interfaces are ok | '1#interface.poe.power.actual.milliwatt'=0mW;;;0;15400
    ...    3
    ...    --interface=1 --add-poe --critical-poe-status='\\\%{poestatus} eq "searching" and \\\%{opstatus} eq "up"'
    ...    CRITICAL: Interface '1' PoE Status : searching | '1#interface.poe.power.actual.milliwatt'=0mW;;;0;15400
    ...    4
    ...    --interface=1 --add-global --add-poe --critical-poe-status='\\\%{opstatus} eq "up"'
    ...    CRITICAL: Interface '1' PoE Status : searching | 'total.interfaces.count'=1;;;0;1 'total.interfaces.admin.up.count'=1;;;0;1 'total.interfaces.admin.down.count'=0;;;0;1 'total.interfaces.operational.up.count'=1;;;0;1 'total.interfaces.operational.down.count'=0;;;0;1 '1#interface.poe.power.actual.milliwatt'=0mW;;;0;15400

Interfaces faults ${tc}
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
    ...    --interface='^(1|2|3)$' --regex-id --add-poe --critical-status=''
    ...    CRITICAL: Interface '2' PoE Status : fault - Interface '3' PoE Status : otherFault | '1#interface.poe.power.actual.milliwatt'=6500mW;;;0;15400 '2#interface.poe.power.actual.milliwatt'=0mW;;;0;15400 '3#interface.poe.power.actual.milliwatt'=0mW;;;0;15400
    ...    2
    ...    --interface=1 --add-poe --warning-poe-power-actual=5000
    ...    WARNING: Interface '1' PoE Power : 6500 mW | '1#interface.poe.power.actual.milliwatt'=6500mW;0:5000;;0;15400
    ...    3
    ...    --interface='^(1|2|3)$' --regex-id --add-poe --critical-status='' --critical-poe-status='\\\%{poestatus} eq "fault"'
    ...    CRITICAL: Interface '2' PoE Status : fault | '1#interface.poe.power.actual.milliwatt'=6500mW;;;0;15400 '2#interface.poe.power.actual.milliwatt'=0mW;;;0;15400 '3#interface.poe.power.actual.milliwatt'=0mW;;;0;15400
