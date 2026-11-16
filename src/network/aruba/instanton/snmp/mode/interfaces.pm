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

package network::aruba::instanton::snmp::mode::interfaces;

use base qw(snmp_standard::mode::interfaces);

use strict;
use warnings;
use centreon::plugins::constants qw(:counters);
use centreon::plugins::templates::catalog_functions qw(catalog_status_threshold_ng);

# POWER-ETHERNET-MIB (RFC 3621): pethPsePortDetectionStatus
my $oid_poe_status = '.1.3.6.1.2.1.105.1.1.1.6';
my $map_poe_status = {
    1 => 'disabled', 2 => 'searching', 3 => 'deliveringPower',
    4 => 'fault', 5 => 'test', 6 => 'otherFault'
};
# vendor PoE MIB (rlPethPsePortTable) published under enterprises.11.2.108
my $oid_poe_power_actual = '.1.3.6.1.4.1.11.2.108.1.1.5'; # rlPethPsePortOutputPower (mW)
my $oid_poe_power_limit = '.1.3.6.1.4.1.11.2.108.1.1.9';  # rlPethPsePortOperPowerLimit (mW)

sub custom_poe_status_output {
    my ($self, %options) = @_;

    return 'PoE Status : ' . $self->{result_values}->{poestatus};
}

sub set_counters {
    my ($self, %options) = @_;

    $self->SUPER::set_counters(%options);

    push @{$self->{maps_counters}->{int}},
        {
            label => 'poe-status',
            filter => 'add_poe',
            type => COUNTER_KIND_TEXT,
            critical_default => '%{poestatus} =~ /fault/i',
            set => {
                key_values => [
                    { name => 'poestatus' }, { name => 'opstatus' },
                    { name => 'admstatus' }, { name => 'display' }
                ],
                closure_custom_output => $self->can('custom_poe_status_output'),
                closure_custom_perfdata => sub { return 0; },
                closure_custom_threshold_check => \&catalog_status_threshold_ng
            }
        },
        { label => 'poe-power-actual', filter => 'add_poe', nlabel => 'interface.poe.power.actual.milliwatt', set => {
                key_values => [ { name => 'poe_power_actual' }, { name => 'poe_power_limit' }, { name => 'display' } ],
                output_template => 'PoE Power : %s mW',
                perfdatas => [
                    { template => '%s', unit => 'mW', min => 0, max => 'poe_power_limit',
                      label_extra_instance => 1, instance_use => 'display' }
                ]
            }
        }
    ;
}

sub new {
    my ($class, %options) = @_;
    my $self = $class->SUPER::new(package => __PACKAGE__, %options);
    bless $self, $class;

    $options{options}->add_options(arguments => {
        'add-poe' => { name => 'add_poe' }
    });

    return $self;
}

sub skip_interface {
    my ($self, %options) = @_;

    return ($self->{checking} =~ /cast|errors|traffic|status|volume|poe/ ? 0 : 1);
}

sub check_options {
    my ($self, %options) = @_;
    $self->SUPER::check_options(%options);

    $self->{checking} .= 'add_poe' if (defined($self->{option_results}->{add_poe}));
}

sub get_poe_ports {
    my ($self, %options) = @_;

    # PoE ports are indexed by <group index>.<port index>, the port index is the ifIndex
    my $ports = {};
    my $snmp_result = $self->{snmp}->get_table(oid => $oid_poe_status);
    foreach (keys %$snmp_result) {
        next if (! /^$oid_poe_status\.(\d+)\.(\d+)$/);
        $ports->{$2} = $1 . '.' . $2;
    }

    return $ports;
}

sub reload_cache_custom {
    my ($self, %options) = @_;

    $options{datas}->{poe_ports} = $self->get_poe_ports();
}

sub custom_load {
    my ($self, %options) = @_;

    return if (!defined($self->{option_results}->{add_poe}));

    # the PoE status variables need the interface status
    $self->load_status() if (!defined($self->{option_results}->{add_status}) && !defined($self->{option_results}->{add_global}));

    # cache files created before the PoE support have no PoE ports
    $self->{poe_ports} = $self->{statefile_cache}->get(name => 'poe_ports') // $self->get_poe_ports();
    my $instances = [];
    foreach (@{$self->{array_interface_selected}}) {
        push @$instances, $self->{poe_ports}->{$_} if (defined($self->{poe_ports}->{$_}));
    }
    return if (scalar(@$instances) <= 0);

    $self->{snmp}->load(
        oids => [ $oid_poe_status, $oid_poe_power_actual, $oid_poe_power_limit ],
        instances => $instances,
        instance_regexp => '^(.*)$'
    );
}

sub custom_add_result {
    my ($self, %options) = @_;

    return if (!defined($self->{option_results}->{add_poe}));
    return if (!defined($self->{poe_ports}->{ $options{instance} }));

    $self->add_result_status(instance => $options{instance}) if (!defined($self->{option_results}->{add_status}));

    my $index = $self->{poe_ports}->{ $options{instance} };
    if (defined($self->{results}->{$oid_poe_status . '.' . $index})) {
        $self->{int}->{ $options{instance} }->{poestatus} = $map_poe_status->{ $self->{results}->{$oid_poe_status . '.' . $index} } // 'unknown';
    }
    if (defined($self->{results}->{$oid_poe_power_actual . '.' . $index})) {
        $self->{int}->{ $options{instance} }->{poe_power_actual} = $self->{results}->{$oid_poe_power_actual . '.' . $index};
        $self->{int}->{ $options{instance} }->{poe_power_limit} = $self->{results}->{$oid_poe_power_limit . '.' . $index} // '';
    }
}

1;

__END__

=head1 MODE

Check interfaces.

=over 8

=item B<--add-global>

Check global port statistics (by default if no --add-* option is set).

=item B<--add-status>

Check interface status.

=item B<--add-duplex-status>

Check duplex status (with --warning-status and --critical-status).

=item B<--add-traffic>

Check interface traffic.

=item B<--add-errors>

Check interface errors.

=item B<--add-cast>

Check interface cast.

=item B<--add-speed>

Check interface speed.

=item B<--add-volume>

Check interface data volume between two checks (not supposed to be graphed, useful for BI reporting).

=item B<--add-poe>

Check Power over Ethernet (PoE) status and power of the interfaces.

=item B<--check-metrics>

If the expression is true, metrics are checked (default: '%{opstatus} eq "up"').

=item B<--warning-status>

Define the conditions to match for the status to be WARNING.
You can use the following variables: %{admstatus}, %{opstatus}, %{duplexstatus}, %{display}

=item B<--critical-status>

Define the conditions to match for the status to be CRITICAL (default: '%{admstatus} eq "up" and %{opstatus} ne "up"').
You can use the following variables: %{admstatus}, %{opstatus}, %{duplexstatus}, %{display}

=item B<--warning-poe-status>

Define the conditions to match for the PoE status to be WARNING.
You can use the following variables: C<%{poestatus}>, C<%{admstatus}>, C<%{opstatus}>, C<%{display}>.

=item B<--critical-poe-status>

Define the conditions to match for the PoE status to be CRITICAL (default: C<'%{poestatus} =~ /fault/i'>).
You can use the following variables: C<%{poestatus}>, C<%{admstatus}>, C<%{opstatus}>, C<%{display}>.

=item B<--warning-total-port>

Thresholds.

=item B<--critical-total-port>

Thresholds.

=item B<--warning-total-admin-up>

Thresholds.

=item B<--critical-total-admin-up>

Thresholds.

=item B<--warning-total-admin-down>

Thresholds.

=item B<--critical-total-admin-down>

Thresholds.

=item B<--warning-total-oper-up>

Thresholds.

=item B<--critical-total-oper-up>

Thresholds.

=item B<--warning-total-oper-down>

Thresholds.

=item B<--critical-total-oper-down>

Thresholds.

=item B<--warning-in-traffic>

Thresholds.

=item B<--critical-in-traffic>

Thresholds.

=item B<--warning-out-traffic>

Thresholds.

=item B<--critical-out-traffic>

Thresholds.

=item B<--warning-in-error>

Thresholds.

=item B<--critical-in-error>

Thresholds.

=item B<--warning-in-discard>

Thresholds.

=item B<--critical-in-discard>

Thresholds.

=item B<--warning-out-error>

Thresholds.

=item B<--critical-out-error>

Thresholds.

=item B<--warning-out-discard>

Thresholds.

=item B<--critical-out-discard>

Thresholds.

=item B<--warning-in-ucast>

Thresholds.

=item B<--critical-in-ucast>

Thresholds.

=item B<--warning-in-bcast>

Thresholds.

=item B<--critical-in-bcast>

Thresholds.

=item B<--warning-in-mcast>

Thresholds.

=item B<--critical-in-mcast>

Thresholds.

=item B<--warning-out-ucast>

Thresholds.

=item B<--critical-out-ucast>

Thresholds.

=item B<--warning-out-bcast>

Thresholds.

=item B<--critical-out-bcast>

Thresholds.

=item B<--warning-out-mcast>

Thresholds.

=item B<--critical-out-mcast>

Thresholds.

=item B<--warning-speed>

Thresholds in b/s.

=item B<--critical-speed>

Thresholds in b/s.

=item B<--warning-poe-power-actual>

Threshold in mW.

=item B<--critical-poe-power-actual>

Threshold in mW.

=item B<--units-traffic>

Units of thresholds for the traffic (default: 'percent_delta') ('percent_delta', 'bps', 'counter').

=item B<--units-errors>

Units of thresholds for errors/discards (default: 'percent_delta') ('percent_delta', 'delta', 'deltaps', 'counter').

=item B<--units-cast>

Units of thresholds for communication types (default: 'percent_delta') ('percent_delta', 'percent', 'delta', 'deltaps', 'counter').

=item B<--nagvis-perfdata>

Display traffic perfdata to be compatible with NagVis widget.

=item B<--interface>

Check only the interfaces with the specified IDs (OID indexes, e.g.: 1,2,...). If empty, all interfaces will be monitored.
To filter on interface names, see --name.

=item B<--name>

With this option, the interfaces will be filtered by name (given in option --interface) instead of OID index. The name matching mode supports regular expressions.

=item B<--regex-id>

With this option, interface IDs will be filtered using the --interface parameter as a regular expression instead of a list of IDs.

=item B<--speed>

Set interface speed for incoming/outgoing traffic (in Mb).

=item B<--speed-in>

Set interface speed for incoming traffic (in Mb).

=item B<--speed-out>

Set interface speed for outgoing traffic (in Mb).

=item B<--map-speed-dsl>

Get interface speed configuration for interfaces of type 'ADSL' and 'VDSL2'.

Syntax: --map-speed-dsl=interface-src-name,interface-dsl-name

E.g: --map-speed-dsl=Et0.835,Et0-vdsl2

=item B<--force-counters64>

Force to use 64 bits counters only. Can be used to improve performance.

=item B<--force-counters32>

Force to use 32-bit counters (even with SNMP versions 2c and 3). To use when 64 bits counters are buggy.

=item B<--reload-cache-time>

Time in minutes before reloading cache file (default: 180).

=item B<--oid-filter>

Define the OID to be used to filter interfaces (default: ifName) (values: ifDesc, ifAlias, ifName, IpAddr).

=item B<--oid-display>

Define the OID that will be used to name the interfaces (default: ifName) (values: ifDesc, ifAlias, ifName, IpAddr).

=item B<--oid-extra-display>

Add an OID to display.

=item B<--display-transform-src> B<--display-transform-dst>

Modify the interface name displayed by using a regular expression.

Example: adding --display-transform-src='eth' --display-transform-dst='ens'  will replace all occurrences of 'eth' with 'ens'

=item B<--show-cache>

Display cache interface data.

=item B<--no-cache-lock>

Set to disable locking when accessing cache.

=back

=cut
