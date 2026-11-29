# frozen_string_literal: true

require 'spec_helper'

describe 'dconf::db' do
  let(:title) { 'example' }
  let(:params) do
    {
      'settings' => {
        'system/proxy/http' => {
          'host' => "'172.16.0.1'",
          'enabled' => 'true',
        },
      },
    }
  end

  on_supported_os.each do |os, os_facts|
    context "on #{os}" do
      let(:facts) { os_facts }

      it { is_expected.to compile }
      it { is_expected.to contain_file('/etc/dconf/db') }
      it { is_expected.to contain_file("/etc/dconf/db/#{title}.d").with_ensure('directory') }
      it { is_expected.to contain_dconf__db_keyfile("#{title}_default") }
      it { is_expected.to contain_file("/etc/dconf/db/#{title}.d/00-#{title}_default") }

      context 'with a custom db_base_dir' do
        let(:pre_condition) { "class { 'dconf': db_base_dir => '/opt/dconf/db' }" }

        it { is_expected.to contain_file("/opt/dconf/db/#{title}.d").with_ensure('directory') }
        it { is_expected.to contain_file("/opt/dconf/db/#{title}.d/locks").with_ensure('directory') }
      end

      context 'with locks' do
        let(:params) do
          super().merge(
            {
              'locks' => [
                '/system/proxy/http/host',
                '/system/proxy/http/enabled',
              ],
            },
          )
        end

        it { is_expected.to contain_file("/etc/dconf/db/#{title}.d/locks").with_ensure('directory') }
        it { is_expected.to contain_dconf__db_locks("#{title}_default") }
        it { is_expected.to contain_file("/etc/dconf/db/#{title}.d/locks/00-#{title}_default") }

        context 'with purge' do
          let(:params) do
            super().merge(
              {
                'purge' => true,
              },
            )
          end

          it { is_expected.to contain_file("/etc/dconf/db/#{title}.d").with_purge(true).that_notifies('Exec[dconf_update]') }
          it { is_expected.to contain_file("/etc/dconf/db/#{title}.d/locks").with_purge(true).that_notifies('Exec[dconf_update]') }
        end
      end
    end
  end
end
