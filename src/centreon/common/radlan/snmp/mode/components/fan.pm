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

package centreon::common::radlan::snmp::mode::components::fan;

use strict;
use warnings;
use centreon::common::radlan::snmp::mode::components::resources qw($rl_envmon_state);

# columns of rlPhdUnitEnvParamEntry:
#   rlPhdUnitEnvParamFan1Status (4) .. rlPhdUnitEnvParamFan6Status (9)
#   rlPhdUnitEnvParamFan1Speed (18) .. rlPhdUnitEnvParamFan6Speed (23), recent firmwares only
my $column_fan1_status = 4;
my $column_fan1_speed = 18;

sub load {}

sub check_fan_stack {
    my ($self) = @_;

    my $oid_entry = $self->{radlan_oids}->{rlPhdUnitEnvParamEntry};
    my $results = $self->{results}->{$oid_entry};
    my $num_fans = $self->{radlan_new} == 1 ? 6 : 5;

    foreach my $oid ($self->{snmp}->oid_lex_sort(keys %$results)) {
        next if ($oid !~ /^$oid_entry\.$column_fan1_status\.(.*)$/);
        my $instance = $1;

        for my $i (1..$num_fans) {
            my $status = $results->{$oid_entry . '.' . ($column_fan1_status + $i - 1) . '.' . $instance};
            next if (!defined($status));
            $status = $rl_envmon_state->{$status} // 'unknown';

            my $instance2 = 'stack.' . $instance . '.fan.' . $i;
            next if ($self->check_filter(section => 'fan', instance => $instance2));
            if ($status =~ /notPresent/i) {
                $self->absent_problem(section => 'fan', instance => $instance2, always_skip => 1);
                next;
            }

            my $speed = $self->{radlan_new} == 1 ? $results->{$oid_entry . '.' . ($column_fan1_speed + $i - 1) . '.' . $instance} : undef;

            $self->{components}->{fan}->{total}++;
            $self->{output}->output_add(
                long_msg => sprintf(
                    "fan '%s' status is '%s' [instance: %s%s]",
                    $instance2,
                    $status,
                    $instance2,
                    defined($speed) ? ', speed: ' . $speed . ' rpm' : ''
                )
            );

            my $exit = $self->get_severity(label => 'default', section => 'fan', value => $status);
            if (!$self->{output}->is_status(value => $exit, compare => 'ok', litteral => 1)) {
                $self->{output}->output_add(
                    severity => $exit,
                    short_msg => sprintf(
                        "Fan '%s' status is '%s'",
                        $instance2,
                        $status
                    )
                );
            }

            next if (!defined($speed));

            my ($exit2, $warn, $crit) = $self->get_severity_numeric(section => 'fan', instance => $instance2, value => $speed);
            if (!$self->{output}->is_status(value => $exit2, compare => 'ok', litteral => 1)) {
                $self->{output}->output_add(
                    severity => $exit2,
                    short_msg => sprintf(
                        "Fan '%s' speed is %s rpm",
                        $instance2,
                        $speed
                    )
                );
            }
            $self->{output}->perfdata_add(
                nlabel => 'hardware.fan.speed.rpm',
                unit => 'rpm',
                instances => $instance2,
                value => $speed,
                warning => $warn,
                critical => $crit,
                min => 0
            );
        }
    }
}

sub check {
    my ($self) = @_;

    $self->{output}->output_add(long_msg => "Checking fans");
    $self->{components}->{fan} = { name => 'fan', total => 0, skip => 0 };
    return if ($self->check_filter(section => 'fan'));

    check_fan_stack($self);
}

1;
