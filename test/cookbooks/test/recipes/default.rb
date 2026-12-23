#
# Cookbook:: test
# Recipe:: default
#
# Copyright:: 2008-2019, Chef Software, Inc
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#    http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

apt_update

cron_package 'cron'
cron_service 'cron' do
  action %i(enable start)
end

##########################
# Test the cron_d resource
##########################

# Create a file with periods as if an older cookbook release had written it. The marker keeps the
# fixture idempotent after cron_d removes the legacy file.
ruby_block 'seed legacy cron.d file with periods' do
  block do
    ::File.write('/etc/cron.d/job.with.periods', 'old junk')
    ::File.write('/etc/cron.d/.job.with.periods.seeded', 'seeded')
  end
  not_if { ::File.exist?('/etc/cron.d/.job.with.periods.seeded') }
end

cron_d 'bizarrely-scheduled-usage-report' do
  minute '*/5'
  hour '1,23'
  day '2-5'
  command '/srv/app/scripts/generate_report'
  user 'appuser'
  action :create
end

cron_d 'test-month-usage-report' do
  minute '0'
  hour '6'
  month '1'
  command '/srv/app/scripts/generate_report'
  user 'appuser'
  action :create
end

cron_d 'test-weekday-usage-report' do
  minute '45'
  hour '13'
  weekday '7'
  command '/srv/app/scripts/generate_report'
  user 'appuser'
  action :create
end

cron_d 'fixnum-job' do
  minute 0
  hour 1
  day 2
  command '/bin/true'
  user 'appuser'
  action :create
end

cron_d 'fixnum-weekdayjob' do
  minute 0
  hour 1
  weekday 2
  command '/bin/true'
  user 'appuser'
  action :create
end

cron_d 'predefined_value_check' do
  predefined_value '@midnight'
  command '/bin/true'
  user 'appuser'
  action :create
end

cron_d 'nil_value_check' do
  command '/bin/true'
  user 'appuser'
  action :create
end

cron_d 'no_value_check' do
  command '/bin/true'
  user 'appuser'
  action :create_if_missing
end

cron_d 'job.with.periods' do
  command '/bin/true'
  user 'appuser'
  action :create_if_missing
end

cron_d 'with_random_delay' do
  command '/bin/true'
  user 'appuser'
  action :create_if_missing
  random_delay 60
end

cron_d 'test-weekday-usage-report2' do
  name 'test-weekday-usage-report' # rubocop:disable Chef/Correctness/ResourceSetsNameProperty
  minute '1'
  hour '1'
  weekday '1'
  command '/this/should/never/run'
  user 'appuser'
  action :create_if_missing
end

ruby_block 'seed cron.d file for delete action' do
  block do
    ::File.write('/etc/cron.d/delete_cron', '* * * * * appuser /bin/true')
    ::File.write('/etc/cron.d/.delete_cron.seeded', 'seeded')
  end
  not_if { ::File.exist?('/etc/cron.d/.delete_cron.seeded') }
end

cron_d 'delete_cron' do
  action :delete
end

##########################
# Test the manage resource
##########################

cron_access 'alice' do
  mode '0600'
  action :allow
end

cron_access 'bob' do
  action :allow
end

cron_access 'tom' do
  action :allow
end

# legacy resource name
cron_manage 'Bill breaks things. Take away cron' do # rubocop: disable Chef/Modernize/CronManageResource
  user 'bill'
  action :deny
end

cron_d 'scheduled.report' do
  month 'jan-mar,dec'
  weekday 'Mon-Fri'
  command '/bin/true'
  mailto ''
  comment "scheduled\nreport"
  environment 'REGION' => 'west coast'
end
