*** Settings ***
Documentation       network::aruba::instanton::snmp::plugin

Resource            ${CURDIR}${/}..${/}..${/}..${/}..${/}resources/import.resource

Suite Setup         Ctn Generic Suite Setup
Suite Teardown      Ctn Generic Suite Teardown
Test Timeout        120s


*** Variables ***
${CMD}      ${CENTREON_PLUGINS}
...         --plugin=network::aruba::instanton::snmp::plugin
...         --mode=classifier-usage
...         --hostname=${HOSTNAME}
...         --snmp-port=${SNMPPORT}
...         --snmp-version=${SNMPVERSION}


*** Test Cases ***
Classifier usage ${tc}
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
    ...    OK: Classifier rules usage: 4 %, used: 4, free: 960 - Unit '1' classifier rules usage: 3 %, used: 28, free: 964 | 'classifier.rules.usage.percentage'=4%;;;0;100 'classifier.rules.usage.count'=4;;;0;964 'classifier.rules.free.count'=960;;;0;964 '1#unit.classifier.rules.usage.percentage'=3%;;;0;100 '1#unit.classifier.rules.usage.count'=28;;;0; '1#unit.classifier.rules.free.count'=964;;;0;
    ...    2
    ...    --warning-usage-prct=3
    ...    WARNING: Classifier rules usage: 4 % | 'classifier.rules.usage.percentage'=4%;0:3;;0;100 'classifier.rules.usage.count'=4;;;0;964 'classifier.rules.free.count'=960;;;0;964 '1#unit.classifier.rules.usage.percentage'=3%;;;0;100 '1#unit.classifier.rules.usage.count'=28;;;0; '1#unit.classifier.rules.free.count'=964;;;0;
    ...    3
    ...    --critical-unit-usage=20
    ...    CRITICAL: Unit '1' classifier rules used: 28 | 'classifier.rules.usage.percentage'=4%;;;0;100 'classifier.rules.usage.count'=4;;;0;964 'classifier.rules.free.count'=960;;;0;964 '1#unit.classifier.rules.usage.percentage'=3%;;;0;100 '1#unit.classifier.rules.usage.count'=28;;0:20;0; '1#unit.classifier.rules.free.count'=964;;;0;
    ...    4
    ...    --exclude-unit=1
    ...    OK: Classifier rules usage: 4 %, used: 4, free: 960 | 'classifier.rules.usage.percentage'=4%;;;0;100 'classifier.rules.usage.count'=4;;;0;964 'classifier.rules.free.count'=960;;;0;964
    ...    5
    ...    --include-unit=2
    ...    OK: Classifier rules usage: 4 %, used: 4, free: 960 | 'classifier.rules.usage.percentage'=4%;;;0;100 'classifier.rules.usage.count'=4;;;0;964 'classifier.rules.free.count'=960;;;0;964

Classifier usage faults ${tc}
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
    ...    --warning-usage-prct=90 --critical-unit-usage-free=:100
    ...    CRITICAL: Unit '1' classifier rules free: 964 WARNING: Classifier rules usage: 92 % | 'classifier.rules.usage.percentage'=92%;0:90;;0;100 'classifier.rules.usage.count'=887;;;0;964 'classifier.rules.free.count'=77;;;0;964 '1#unit.classifier.rules.usage.percentage'=91%;;;0;100 '1#unit.classifier.rules.usage.count'=28;;;0; '1#unit.classifier.rules.free.count'=964;;0:100;0;
