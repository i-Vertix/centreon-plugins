#
# Copyright 2024-Present Centreon (http://www.centreon.com/)
#
# Centreon is a full-fledged industry-strength solution that meets
# the needs in IT infrastructure and application monitoring for
# service performance.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

package centreon::common::radlan::snmp::mode::components::resources;

use strict;
use warnings;
use Exporter;

our $rl_envmon_state;
our $radlan_default_oid_root;

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(
    $rl_envmon_state
    $radlan_default_oid_root
    radlan_oids
);

$rl_envmon_state = {
    1 => 'normal',
    2 => 'warning',
    3 => 'critical',
    4 => 'shutdown',
    5 => 'notPresent',
    6 => 'notFunctioning',
    7 => 'notAvailable',
    8 => 'backingUp',
    9 => 'readingFailed'
};

# Radlan (Marvell) devices publish their private MIB under enterprises.89.
# OEM firmwares (e.g. HPE/Aruba Instant On switches) publish the same tree under another root.
$radlan_default_oid_root = '.1.3.6.1.4.1.89';

sub radlan_oids {
    my (%options) = @_;

    my $root = $options{oid_root} // $radlan_default_oid_root;
    return {
        rlPhdUnitEnvParamEntry    => $root . '.53.15.1',
        rlEnvMonSupplyStatusEntry => $root . '.83.1.2.1'
    };
}

1;
