# frozen_string_literal: true

provides :cron_d
unified_mode true

property :cron_name, String,
          name_property: true

property :cookbook, String,
          default: 'cron'

property :predefined_value, String,
          equal_to: %w(@reboot @yearly @annually @monthly @weekly @daily @midnight @hourly)

property :minute, [Integer, String],
          default: '*',
          callbacks: {
            'should be a valid minute spec' => ->(spec) { ::Cron::Cookbook::CronHelpers.validate_numeric(spec, 0, 59) },
          }

property :hour, [Integer, String],
          default: '*',
          callbacks: {
            'should be a valid hour spec' => ->(spec) { ::Cron::Cookbook::CronHelpers.validate_numeric(spec, 0, 23) },
          }

property :day, [Integer, String],
          default: '*',
          callbacks: {
            'should be a valid day spec' => ->(spec) { ::Cron::Cookbook::CronHelpers.validate_numeric(spec, 1, 31) },
          }

property :month, [Integer, String],
          default: '*',
          callbacks: {
            'should be a valid month spec' => ->(spec) { ::Cron::Cookbook::CronHelpers.validate_month(spec) },
          }

property :weekday, [Integer, String],
          default: '*',
          callbacks: {
            'should be a valid weekday spec' => ->(spec) { ::Cron::Cookbook::CronHelpers.validate_dow(spec) },
          }

property :command, String, callbacks: { 'must not be blank' => proc { |v| !v.strip.empty? } }
property :file_group, String
property :template_source, String, default: 'cron.d.erb'
property :mailfrom, String, regex: /\A[^\r\n]+\z/
property :cron_tz, String, regex: /\A\S+\z/

property :user, String,
          default: 'root'

property :mailto, String

property :path, String

property :home, String

property :shell, String

property :comment, String

property :environment, Hash,
          callbacks: {
            'must contain variable names and single-line values' => proc do |vars|
              vars.all? { |key, value| key.to_s.match?(/\A[A-Za-z_]\w*\z/) && !value.to_s.match?(/[\r\n]/) }
            end,
          },
          default: {}

property :mode, [String, Integer],
          default: '0600'

property :random_delay, Integer, callbacks: { 'must be nonnegative' => proc { |v| v >= 0 } }

default_action :create

action_class do
  def sanitized_name
    new_resource.cron_name.tr('.', '-')
  end

  def required_properties_set?
    raise Chef::Exceptions::ValidationFailed, 'command is a required property' unless action.eql?(:delete) || !new_resource.command.nil?
  end

  def platform_check
    raise 'The cron_d resource requires Linux as it needs support for the cron.d directory functionality.' unless node['os'] == 'linux'
  end

  def create_template(create_action)
    platform_check
    required_properties_set?

    # cleanup the legacy named job if it exists
    file "#{new_resource.cron_name} legacy named cron.d file" do # rubocop:disable Chef/Modernize/CronDFileOrTemplate
      path "/etc/cron.d/#{new_resource.cron_name}"
      action :delete
      only_if { new_resource.cron_name != sanitized_name }
    end

    template "/etc/cron.d/#{sanitized_name}" do # rubocop:disable Chef/Modernize/CronDFileOrTemplate
      cookbook new_resource.cookbook
      source new_resource.template_source
      group new_resource.file_group if new_resource.file_group
      mode new_resource.mode
      variables(
        name: sanitized_name,
        predefined_value: new_resource.predefined_value,
        minute: new_resource.minute,
        hour: new_resource.hour,
        day: new_resource.day,
        month: ::Cron::Cookbook::CronHelpers.month_numbers(new_resource.month),
        weekday: ::Cron::Cookbook::CronHelpers.weekday_numbers(new_resource.weekday),
        command: new_resource.command,
        user: new_resource.user,
        mailto: new_resource.mailto,
        mailfrom: new_resource.mailfrom,
        cron_tz: new_resource.cron_tz,
        path: new_resource.path,
        home: new_resource.home,
        shell: new_resource.shell,
        comment: new_resource.comment,
        random_delay: new_resource.random_delay,
        environment: new_resource.environment
      )
      action create_action
    end
  end
end

%i(create create_if_missing).each do |action_type|
  send(:action, action_type) { create_template(action) }
end

action :delete do
  # cleanup the legacy named job if it exists
  file 'legacy named cron.d file' do # rubocop:disable Chef/Modernize/CronDFileOrTemplate
    path "/etc/cron.d/#{new_resource.cron_name}"
    action :delete
  end

  file "/etc/cron.d/#{sanitized_name}" do # rubocop:disable Chef/Modernize/CronDFileOrTemplate
    action :delete
  end
end
