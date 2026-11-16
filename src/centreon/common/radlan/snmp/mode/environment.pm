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

package centreon::common::radlan::snmp::mode::environment;

use base qw(centreon::plugins::templates::hardware);

use strict;
use warnings;
use centreon::common::radlan::snmp::mode::components::resources qw(radlan_oids);

sub set_system {
    my ($self, %options) = @_;

    $self->{regexp_threshold_numeric_check_section_option} = '^(temperature|fan|poe)$';

    $self->{cb_hook2} = 'snmp_execute';

    $self->{thresholds} = {
        default => [
            ['normal', 'OK'],
            ['notPresent', 'OK'],
            ['warning', 'WARNING'],
            ['critical', 'CRITICAL'],
            ['shutdown', 'CRITICAL'],
            ['notFunctioning', 'CRITICAL'],
        ],
        temperature => [
            ['ok', 'OK'],
            ['unavailable', 'OK'],
            ['nonoperational', 'CRITICAL'],
        ],
        poe => [
            ['on', 'OK'],
            ['off', 'OK'],
            ['faulty', 'CRITICAL'],
        ]
    };

    $self->{components_path} = 'centreon::common::radlan::snmp::mode::components';
    $self->{components_module} = ['psu', 'fan', 'temperature', 'poe'];
}

sub snmp_execute {
    my ($self, %options) = @_;

    my $oid_entry = $self->{radlan_oids}->{rlPhdUnitEnvParamEntry};
    $self->{snmp} = $options{snmp};
    push @{$self->{request}}, {
        oid => $oid_entry,
        start => $oid_entry . '.2', # rlPhdUnitEnvParamMainPSStatus
        end => $oid_entry . '.23'   # rlPhdUnitEnvParamFan6Speed
    };
    $self->{results} = $self->{snmp}->get_multiple_table(oids => $self->{request});

    # rlPhdUnitEnvParamMonitorAutoRecoveryEnable only exists with the new table layout
    $self->{radlan_new} = 0;
    foreach (keys %{$self->{results}->{$oid_entry}}) {
        if (/^$oid_entry\.15\./) {
            $self->{radlan_new} = 1;
            last;
        }
    }
}

sub new {
    my ($class, %options) = @_;
    my $self = $class->SUPER::new(package => __PACKAGE__, %options, force_new_perfdata => 1);
    bless $self, $class;

    # oid_root can be set by the plugin (modes_options) for OEM firmwares
    $self->{radlan_oids} = radlan_oids(oid_root => $options{oid_root});

    $options{options}->add_options(arguments => {
    });

    return $self;
}

1;

__END__

=head1 MODE

Check environment (power supplies, fans, temperature and PoE power sources).

=over 8

=item B<--component>

Which component to check (default: C<.*>).
Can be: C<fan>, C<psu>, C<temperature>, C<poe>.

=item B<--filter>

Exclude the items given as a comma-separated list (example: C<--filter=psu>).
You can also exclude items from specific instances: C<--filter=psu,0>.

=item B<--absent-problem>

Return an error if an entity is not present (default is skipping). Comma-separated list.
Can be specific or global: C<--absent-problem=fan#2#>.

=item B<--no-component>

Define the expected status if no components are found (default: critical).

=item B<--threshold-overload>

Use this option to override the status returned by the plugin when the status label matches a regular expression (syntax: section,[instance,]status,regexp).
Example: C<--threshold-overload='fan,CRITICAL,^(?!(normal)$)'>.

=item B<--warning>

Set warning threshold for C<temperature> (degree centigrade), C<fan> (rpm) and C<poe> (consumption in W) (syntax: type,regexp,threshold).
Example: C<--warning='temperature,.*,30'>.
Without a C<temperature> threshold, the thresholds configured on the device are used when available.
Without a C<poe> threshold, the usage threshold configured on the device is used as warning threshold.

=item B<--critical>

Set critical threshold for C<temperature> (degree centigrade), C<fan> (rpm) and C<poe> (consumption in W) (syntax: type,regexp,threshold).
Example: C<--critical='fan,.*,1000:'>.

=item B<--warning-count-fan>

Define the warning threshold for the number of fans.

=item B<--critical-count-fan>

Define the critical threshold for the number of fans.

=item B<--warning-count-psu>

Define the warning threshold for the number of power supplies.

=item B<--critical-count-psu>

Define the critical threshold for the number of power supplies.

=item B<--warning-count-temperature>

Define the warning threshold for the number of temperature sensors.

=item B<--critical-count-temperature>

Define the critical threshold for the number of temperature sensors.

=item B<--warning-count-poe>

Define the warning threshold for the number of PoE power sources.

=item B<--critical-count-poe>

Define the critical threshold for the number of PoE power sources.

=back

=cut
