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

package network::aruba::instanton::snmp::mode::classifierusage;

use base qw(centreon::plugins::templates::counter);

use strict;
use warnings;
use centreon::plugins::constants qw(:counters :values);
use centreon::plugins::misc qw/is_excluded/;

sub prefix_system_output {
    my ($self, %options) = @_;

    return 'Classifier rules ';
}

sub prefix_unit_output {
    my ($self, %options) = @_;

    return "Unit '" . $options{instance_value}->{display} . "' classifier rules ";
}

sub set_counters {
    my ($self, %options) = @_;

    $self->{maps_counters_type} = [
        { name => 'system', type => COUNTER_TYPE_GLOBAL, cb_prefix_output => 'prefix_system_output', skipped_code => { NO_VALUE() => 1 } },
        { name => 'units', type => COUNTER_TYPE_INSTANCE, cb_prefix_output => 'prefix_unit_output',
          message_multiple => 'All units classifier rules usages are ok', skipped_code => { NO_VALUE() => 1 } }
    ];

    $self->{maps_counters}->{system} = [
        { label => 'usage-prct', nlabel => 'classifier.rules.usage.percentage', set => {
                key_values => [ { name => 'prct_used' } ],
                output_template => 'usage: %s %%',
                perfdatas => [
                    { template => '%s', min => 0, max => 100, unit => '%' }
                ]
            }
        },
        { label => 'usage', nlabel => 'classifier.rules.usage.count', set => {
                key_values => [ { name => 'used' }, { name => 'max' } ],
                output_template => 'used: %s',
                perfdatas => [
                    { template => '%s', min => 0, max => 'max' }
                ]
            }
        },
        { label => 'usage-free', nlabel => 'classifier.rules.free.count', set => {
                key_values => [ { name => 'free' }, { name => 'max' } ],
                output_template => 'free: %s',
                perfdatas => [
                    { template => '%s', min => 0, max => 'max' }
                ]
            }
        }
    ];

    $self->{maps_counters}->{units} = [
        { label => 'unit-usage-prct', nlabel => 'unit.classifier.rules.usage.percentage', set => {
                key_values => [ { name => 'prct_used' }, { name => 'display' } ],
                output_template => 'usage: %s %%',
                perfdatas => [
                    { template => '%s', min => 0, max => 100, unit => '%', label_extra_instance => 1, instance_use => 'display' }
                ]
            }
        },
        { label => 'unit-usage', nlabel => 'unit.classifier.rules.usage.count', set => {
                key_values => [ { name => 'used' }, { name => 'display' } ],
                output_template => 'used: %s',
                perfdatas => [
                    { template => '%s', min => 0, label_extra_instance => 1, instance_use => 'display' }
                ]
            }
        },
        { label => 'unit-usage-free', nlabel => 'unit.classifier.rules.free.count', set => {
                key_values => [ { name => 'free' }, { name => 'display' } ],
                output_template => 'free: %s',
                perfdatas => [
                    { template => '%s', min => 0, label_extra_instance => 1, instance_use => 'display' }
                ]
            }
        }
    ];
}

sub new {
    my ($class, %options) = @_;
    my $self = $class->SUPER::new(package => __PACKAGE__, %options, force_new_perfdata => 1);
    bless $self, $class;

    $options{options}->add_options(arguments => {
        'include-unit:s' => { name => 'include_unit', default => '' },
        'exclude-unit:s' => { name => 'exclude_unit', default => '' }
    });

    return $self;
}

# HPE-QOS-CLI-MIB::rlQosClassifierUtilization
my $oid_rlQosClassifierUtilization = '.1.3.6.1.4.1.11.2.88.36';
my $oid_rlQosClassifierUtilizationEntry = $oid_rlQosClassifierUtilization . '.1.1';
my $mapping_unit = {
    prct_used => { oid => $oid_rlQosClassifierUtilizationEntry . '.2' }, # rlQosClassifierUtilizationPercent
    used      => { oid => $oid_rlQosClassifierUtilizationEntry . '.3' }, # rlQosClassifierUtilizationRulesNumber
    free      => { oid => $oid_rlQosClassifierUtilizationEntry . '.4' }  # rlQosClassifierUtilizationFreeRulesNumber
};
my $mapping_system = {
    prct_used => { oid => $oid_rlQosClassifierUtilization . '.2' }, # rlQosClassifierUtilizationSystem
    used      => { oid => $oid_rlQosClassifierUtilization . '.3' }, # rlQosClassifierRulesNumberUtilizationSystem
    free      => { oid => $oid_rlQosClassifierUtilization . '.4' }, # rlQosClassifierFreeRulesNumUtilizationSystem
    max       => { oid => $oid_rlQosClassifierUtilization . '.5' }  # rlQosClassifierMaxRulesNumberUtilizationSystem
};

sub manage_selection {
    my ($self, %options) = @_;

    my $snmp_result = $options{snmp}->get_table(
        oid => $oid_rlQosClassifierUtilization,
        nothing_quit => 1
    );

    $self->{system} = $options{snmp}->map_instance(mapping => $mapping_system, results => $snmp_result, instance => 0);

    $self->{units} = {};
    foreach my $oid (keys %$snmp_result) {
        next if ($oid !~ /^$mapping_unit->{prct_used}->{oid}\.(\d+)$/);
        my $instance = $1;

        next if is_excluded($instance, $self->{option_results}->{include_unit}, $self->{option_results}->{exclude_unit}, output => $self->{output});

        $self->{units}->{$instance} = {
            display => $instance,
            %{$options{snmp}->map_instance(mapping => $mapping_unit, results => $snmp_result, instance => $instance)}
        };
    }

    $self->{output}->option_exit(short_msg => 'No classifier rules usage found.')
        unless defined($self->{system}->{prct_used}) || %{$self->{units}};
}

1;

__END__

=head1 MODE

Check the usage of the QoS and access list classifier rules (C<TCAM>) of the switch, for the whole system and per stack unit.

=over 8

=item B<--include-unit>

Filter units by ID (can be a regexp).

=item B<--exclude-unit>

Exclude units by ID (can be a regexp).

=item B<--warning-usage-prct>

Warning threshold for the classifier rules usage of the system (%).

=item B<--critical-usage-prct>

Critical threshold for the classifier rules usage of the system (%).

=item B<--warning-usage>

Warning threshold for the number of used classifier rules of the system.

=item B<--critical-usage>

Critical threshold for the number of used classifier rules of the system.

=item B<--warning-usage-free>

Warning threshold for the number of free classifier rules of the system.

=item B<--critical-usage-free>

Critical threshold for the number of free classifier rules of the system.

=item B<--warning-unit-usage-prct>

Warning threshold for the classifier rules usage of a unit (%).

=item B<--critical-unit-usage-prct>

Critical threshold for the classifier rules usage of a unit (%).

=item B<--warning-unit-usage>

Warning threshold for the number of used classifier rules of a unit.

=item B<--critical-unit-usage>

Critical threshold for the number of used classifier rules of a unit.

=item B<--warning-unit-usage-free>

Warning threshold for the number of free classifier rules of a unit.

=item B<--critical-unit-usage-free>

Critical threshold for the number of free classifier rules of a unit.

=back

=cut
