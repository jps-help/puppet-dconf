# frozen_string_literal: true

require 'spec_helper'

describe 'dconf::db' do
  let(:title) { 'example' }
  let(:pre_condition) { 'include dconf' }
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

        context 'with ensure absent' do
          let(:params) do
            super().merge(
              {
                'ensure' => 'absent',
              },
            )
          end

          it { is_expected.to compile.with_all_deps }
          it { is_expected.to contain_file("/etc/dconf/db/#{title}.d").with_ensure('absent').with_force(true) }
          it { is_expected.to contain_file("/etc/dconf/db/#{title}").with_ensure('absent').that_requires("File[/etc/dconf/db/#{title}.d]").that_notifies('Exec[dconf_update]') }
          it { is_expected.not_to contain_dconf__db_keyfile("#{title}_default") }
          it { is_expected.not_to contain_dconf__db_locks("#{title}_default") }
          it { is_expected.not_to contain_file("/etc/dconf/db/#{title}.d/locks") }
        end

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

      context 'with an additional keyfile in the same db' do
        let(:post_condition) do
          <<~PUPPET
            dconf::db_keyfile { '#{title}_extra':
              parent_db => '/etc/dconf/db/#{title}.d',
              settings  => { 'org/gnome/desktop/privacy' => { 'disable-microphone' => 'true' } },
            }
          PUPPET
        end

        it { is_expected.to compile.with_all_deps }
        it { is_expected.to contain_file("/etc/dconf/db/#{title}.d/50-#{title}_extra").that_requires("File[/etc/dconf/db/#{title}.d]") }
      end
    end
  end
end
