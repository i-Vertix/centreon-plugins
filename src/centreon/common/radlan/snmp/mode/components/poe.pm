#
# Copyright 2026-Present Centreon (http://www.centreon.com/)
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

package centreon::common::radlan::snmp::mode::components::poe;

use strict;
use warnings;

# POWER-ETHERNET-MIB (RFC 3621): power sources (PSE) of the PoE ports
my $map_poe_status = { 1 => 'on', 2 => 'off', 3 => 'faulty' };

my $oid_pethMainPseEntry = '.1.3.6.1.2.1.105.1.3.1.1';
my $mapping = {
    pethMainPsePower            => { oid => $oid_pethMainPseEntry . '.2' }, # W
    pethMainPseOperStatus       => { oid => $oid_pethMainPseEntry . '.3', map => $map_poe_status },
    pethMainPseConsumptionPower => { oid => $oid_pethMainPseEntry . '.4' }, # W
    pethMainPseUsageThreshold   => { oid => $oid_pethMainPseEntry . '.5' }  # %
};

sub load {
    my ($self) = @_;

    push @{$self->{request}}, {
        oid => $oid_pethMainPseEntry,
        start => $mapping->{pethMainPsePower}->{oid},
        end => $mapping->{pethMainPseUsageThreshold}->{oid}
    };
}

sub check {
    my ($self) = @_;

    $self->{output}->output_add(long_msg => "Checking PoE power sources");
    $self->{components}->{poe} = { name => 'poe', total => 0, skip => 0 };
    return if ($self->check_filter(section => 'poe'));

    foreach my $oid ($self->{snmp}->oid_lex_sort(keys %{$self->{results}->{$oid_pethMainPseEntry}})) {
        next if ($oid !~ /^$mapping->{pethMainPseOperStatus}->{oid}\.(.*)$/);
        my $instance = $1;
        my $result = $self->{snmp}->map_instance(mapping => $mapping, results => $self->{results}->{$oid_pethMainPseEntry}, instance => $instance);

        next if ($self->check_filter(section => 'poe', instance => $instance));
        $self->{components}->{poe}->{total}++;

        $self->{output}->output_add(
            long_msg => sprintf(
                "PoE power source '%s' status is '%s' [instance: %s, power: %s W / %s W]",
                $instance,
                $result->{pethMainPseOperStatus},
                $instance,
                $result->{pethMainPseConsumptionPower} // '-',
                $result->{pethMainPsePower} // '-'
            )
        );

        my $exit = $self->get_severity(section => 'poe', value => $result->{pethMainPseOperStatus});
        if (!$self->{output}->is_status(value => $exit, compare => 'ok', litteral => 1)) {
            $self->{output}->output_add(
                severity => $exit,
                short_msg => sprintf(
                    "PoE power source '%s' status is '%s'",
                    $instance,
                    $result->{pethMainPseOperStatus}
                )
            );
        }

        next if (!defined($result->{pethMainPseConsumptionPower}));

        my ($exit2, $warn, $crit, $checked) = $self->get_severity_numeric(section => 'poe', instance => $instance, value => $result->{pethMainPseConsumptionPower});
        # without user thresholds, use the usage threshold configured on the device
        if ($checked == 0 && defined($result->{pethMainPsePower}) && $result->{pethMainPsePower} > 0 &&
            defined($result->{pethMainPseUsageThreshold}) && $result->{pethMainPseUsageThreshold} > 0) {
            my $warn_th = ':' . int($result->{pethMainPsePower} * $result->{pethMainPseUsageThreshold} / 100);
            $self->{perfdata}->threshold_validate(label => 'warning-poe-instance-' . $instance, value => $warn_th);

            $exit2 = $self->{perfdata}->threshold_check(
                value => $result->{pethMainPseConsumptionPower},
                threshold => [ { label => 'warning-poe-instance-' . $instance, exit_litteral => 'warning' } ]
            );
            $warn = $self->{perfdata}->get_perfdata_for_output(label => 'warning-poe-instance-' . $instance);
        }

        if (!$self->{output}->is_status(value => $exit2, compare => 'ok', litteral => 1)) {
            $self->{output}->output_add(
                severity => $exit2,
                short_msg => sprintf(
                    "PoE power source '%s' consumption is %s W",
                    $instance,
                    $result->{pethMainPseConsumptionPower}
                )
            );
        }
        $self->{output}->perfdata_add(
            label => 'poe_power',
            nlabel => 'hardware.poe.power.watt',
            unit => 'W',
            instances => $instance,
            value => $result->{pethMainPseConsumptionPower},
            warning => $warn,
            critical => $crit,
            min => 0,
            max => $result->{pethMainPsePower}
        );
    }
}

1;
