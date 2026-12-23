# frozen_string_literal: true

require 'spec_helper'

describe 'cron schedules and controls' do
  platform 'ubuntu', '24.04'
  step_into :cron_d, :cron_package
  let(:path) { '/etc/cron.d/batch-job' }

  context 'with optional controls' do
    recipe do
      cron_d 'batch.job' do
        command '/bin/true'
        month 'jan-Mar,dec'
        weekday 'MON-fri'
        cron_tz 'Europe/London'
        mailfrom 'jobs@example.org'
        mailto ''
        random_delay 0
        comment "one\ntwo"
        environment 'MESSAGE' => 'hello world', 'EMPTY' => ''
        file_group 'ops'
      end
    end

    it { is_expected.to create_template(path).with(group: 'ops') }
    it 'renders cron syntax and preserves literal values' do
      ['* * * 1-3,12 1-5 root /bin/true', 'CRON_TZ=Europe/London', 'MAILFROM=jobs@example.org',
       'MAILTO=""', 'MESSAGE="hello world"', 'EMPTY=""', '# one', '# two', 'RANDOM_DELAY=0'].each do |line|
        is_expected.to render_file(path).with_content(/^#{Regexp.escape(line)}$/)
      end
    end
  end

  context 'with invalid values' do
    recipe do
      cron_d 'batch.job' do
        command '/bin/true'
      end
    end

    it 'rejects malformed expressions and invalid settings' do
      resource = chef_run.find_resource(:cron_d, 'batch.job')
      ['', '1,', '1-', '*/0', '5-1', '*/2/3', '1-2-3', '0/5', '1,,2'].each do |bad|
        expect { resource.minute(bad) }.to raise_error(Chef::Exceptions::ValidationFailed)
      end
      expect { resource.month('*/jan') }.to raise_error(Chef::Exceptions::ValidationFailed)
      expect { resource.random_delay(-1) }.to raise_error(Chef::Exceptions::ValidationFailed)
      expect { resource.environment('A B' => 'x') }.to raise_error(Chef::Exceptions::ValidationFailed)
      expect { resource.command('  ') }.to raise_error(Chef::Exceptions::ValidationFailed)
    end
  end

  context 'with custom sources' do
    recipe do
      cron_package 'cron' do
        package_version '3.0'
      end
      cron_d 'batch.job' do
        template_source 'custom.erb'
        command '/bin/true'
      end
    end
    it { is_expected.to install_package('cron').with(version: '3.0') }
    it { is_expected.to create_template(path).with(source: 'custom.erb') }
  end
end
