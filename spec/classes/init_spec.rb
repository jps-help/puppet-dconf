# frozen_string_literal: true

require 'spec_helper'

describe 'dconf' do
  on_supported_os.each do |os, os_facts|
    context "on #{os}" do
      let(:facts) { os_facts }

      it { is_expected.to compile.with_all_deps }
      it { is_expected.to contain_file('/etc/dconf') }
      it { is_expected.to contain_file('/etc/dconf/db') }
      it { is_expected.to contain_file('/etc/dconf/profile') }
      case os_facts[:os]['family']
      when 'Debian'
        it { is_expected.to contain_package('dconf-cli').with_ensure('installed') }
      when 'RedHat'
        it { is_expected.to contain_package('dconf').with_ensure('installed') }
      end
    end
  end
end
