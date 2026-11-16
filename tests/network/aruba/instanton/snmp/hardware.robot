*** Settings ***
Documentation       network::aruba::instanton::snmp::plugin

Resource            ${CURDIR}${/}..${/}..${/}..${/}..${/}resources/import.resource

Suite Setup         Ctn Generic Suite Setup
Suite Teardown      Ctn Generic Suite Teardown
Test Timeout        120s


*** Variables ***
${CMD}      ${CENTREON_PLUGINS}
...         --plugin=network::aruba::instanton::snmp::plugin
...         --mode=hardware
...         --hostname=${HOSTNAME}
...         --snmp-port=${SNMPPORT}
...         --snmp-version=${SNMPVERSION}


*** Test Cases ***
Hardware ${tc}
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
    ...    OK: All 11 components are ok [1/6 fan, 1/1 poe, 2/3 psu, 1/1 temperatures]. | 'stack.1.fan.1#hardware.fan.speed.rpm'=3975rpm;;;0; '1#hardware.temperature.celsius'=58C;0:103;0:108;; '1#hardware.poe.power.watt'=0W;0:351;;0;370 'hardware.fan.count'=1;;;; 'hardware.poe.count'=1;;;; 'hardware.psu.count'=2;;;; 'hardware.temperature.count'=1;;;;
    ...    2
    ...    --component=fan
    ...    OK: All 6 components are ok [1/6 fan]. | 'stack.1.fan.1#hardware.fan.speed.rpm'=3975rpm;;;0; 'hardware.fan.count'=1;;;;
    ...    3
    ...    --component=psu
    ...    OK: All 3 components are ok [2/3 psu]. | 'hardware.psu.count'=2;;;;
    ...    4
    ...    --absent-problem=fan
    ...    CRITICAL: Component 'fan' instance 'stack.1.fan.2' is not present - Component 'fan' instance 'stack.1.fan.3' is not present - Component 'fan' instance 'stack.1.fan.4' is not present - Component 'fan' instance 'stack.1.fan.5' is not present - Component 'fan' instance 'stack.1.fan.6' is not present | 'stack.1.fan.1#hardware.fan.speed.rpm'=3975rpm;;;0; '1#hardware.temperature.celsius'=58C;0:103;0:108;; '1#hardware.poe.power.watt'=0W;0:351;;0;370 'hardware.fan.count'=1;;;; 'hardware.poe.count'=1;;;; 'hardware.psu.count'=2;;;; 'hardware.temperature.count'=1;;;;
    ...    5
    ...    --warning='fan,.*,4000:' --critical='temperature,.*,50'
    ...    CRITICAL: Temperature '1' is 58 degree centigrade WARNING: Fan 'stack.1.fan.1' speed is 3975 rpm | 'stack.1.fan.1#hardware.fan.speed.rpm'=3975rpm;4000:;;0; '1#hardware.temperature.celsius'=58C;;0:50;; '1#hardware.poe.power.watt'=0W;0:351;;0;370 'hardware.fan.count'=1;;;; 'hardware.poe.count'=1;;;; 'hardware.psu.count'=2;;;; 'hardware.temperature.count'=1;;;;
    ...    6
    ...    --component=poe
    ...    OK: All 1 components are ok [1/1 poe]. | '1#hardware.poe.power.watt'=0W;0:351;;0;370 'hardware.poe.count'=1;;;;

Hardware faults ${tc}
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
    ...    ${EMPTY}
    ...    CRITICAL: Power supply 'ps1_unit1' status is 'notFunctioning' - Fan 'stack.1.fan.1' status is 'critical' - PoE power source '1' status is 'faulty' WARNING: Temperature '1' is 105 degree centigrade | 'stack.1.fan.1#hardware.fan.speed.rpm'=3975rpm;;;0; 'stack.1.fan.2#hardware.fan.speed.rpm'=1200rpm;;;0; '1#hardware.temperature.celsius'=105C;0:103;0:108;; '1#hardware.poe.power.watt'=350W;0:351;;0;370 'hardware.fan.count'=2;;;; 'hardware.poe.count'=1;;;; 'hardware.psu.count'=2;;;; 'hardware.temperature.count'=1;;;;
    ...    2
    ...    --component=poe --threshold-overload='poe,OK,faulty' --warning='poe,.*,300'
    ...    WARNING: PoE power source '1' consumption is 350 W | '1#hardware.poe.power.watt'=350W;0:300;;0;370 'hardware.poe.count'=1;;;;
    ...    3
    ...    --component=poe --threshold-overload='poe,OK,faulty'
    ...    OK: All 1 components are ok [1/1 poe]. | '1#hardware.poe.power.watt'=350W;0:351;;0;370 'hardware.poe.count'=1;;;;
