# @summary Create dconf db keyfiles
#
# @example Create a dconf db keyfile with given settings
#   dconf::db { 'local':
#     settings => {
#       'system/proxy/http' => {
#         'host' => "'172.16.0.1'",
#         'enabled' => 'true',
#       },
#       'org/gnome/desktop/background' => {
#         'picture-uri' => 'file:///usr/local/rupert-corp/company-wallpaper.jpeg',
#       },
#     },
#   }
#
# @example Lockdown dconf settings
#   dconf::db { 'local':
#     settings => {
#       'system/proxy/http' => {
#         'host' => "'172.16.0.1'",
#         'enabled' => 'true',
#       },
#     locks => [
#       'system/proxy/http/host',
#       'system/proxy/http/enabled',
#     ],
#
# @example Managing multiple config files for the same db
#   dconf::db { 'system-proxy':
#     db_dir      => '/etc/dconf/db/local.d',
#     db_filename => 'system-proxy',
#     settings    => {
#       'system/proxy/http' => {
#         'host'    => "'172.16.0.1'",
#         'enabled' => 'true',
#       },
#     },
#   }
#   dconf::db { 'disable-microphone':
#     db_dir      => '/etc/dconf/db/local.d',
#     db_filename => 'disable-micrphone',
#     settings    => {
#       'org/gnome/desktop/privacy' => {
#         'disable-microphone' => 'true',
#       },
#     },
#   }
#
# @param settings Hash of dconf settings
#
# @param locks Array of dconf settings to lock
#
# @param db_dir Absolute path of the dconf db directory. Defaults to `${dconf::db_base_dir}/${name}.d`
#
# @param db_filename Name of the dconf db file
#
# @param db_file Absolute path of the dconf db file
#
# @param locks_dir Absolute path of the dconf db locks directory. Defaults to `${db_dir}/locks`
#
# @param locks_filename Name of the dconf locks file
#
# @param locks_file Absolute path of the dconf db locks file
#
# @param db_dir_mode File permissions for dconf db directory
#
# @param db_file_mode File permissions for dconf db file
#
# @param locks_dir_mode File permissions for dconf db locks directory
#
# @param locks_file_mode File permissions for dconf db locks file
#
# @param purge Whether to purge unmanaged files (keyfiles and lock files)
#
# @param ensure Whether to ensure presence or absence of the resource
#
define dconf::db (
  Optional[Hash] $settings = undef,
  Optional[Array] $locks = undef,
  Optional[Stdlib::Absolutepath] $db_dir = undef,
  String $db_filename = "${name}_default",
  Optional[Stdlib::Absolutepath] $db_file = undef,
  Optional[Stdlib::Absolutepath] $locks_dir = undef,
  String $locks_filename = $db_filename,
  Optional[Stdlib::Absolutepath] $locks_file = undef,
  String $db_dir_mode  = '0755',
  String $db_file_mode = '0644',
  String $locks_dir_mode = '0755',
  String $locks_file_mode = '0644',
  Boolean $purge = true,
  Enum['present','absent'] $ensure = 'present',
) {
  include dconf

  $_db_dir = pick($db_dir, "${dconf::db_base_dir}/${name}.d")
  $_locks_dir = pick($locks_dir, "${_db_dir}/locks")

  case $ensure {
    'present': {
      # Settings
      file { $_db_dir:
        ensure  => 'directory',
        mode    => $db_dir_mode,
        purge   => $purge,
        recurse => $purge,
        force   => $purge,
        notify  => Exec['dconf_update'],
      }
      if $settings {
        dconf::db_keyfile { $db_filename:
          ensure    => $ensure,
          settings  => $settings,
          parent_db => $_db_dir,
          priority  => '00',
        }
      }
      # Locks
      file { $_locks_dir:
        ensure  => 'directory',
        mode    => $locks_dir_mode,
        purge   => $purge,
        recurse => $purge,
        notify  => Exec['dconf_update'],
      }
      if $locks {
        dconf::db_locks { $locks_filename:
          ensure    => $ensure,
          locks     => $locks,
          parent_db => $_db_dir,
          priority  => '00',
        }
      }
    }
    'absent': {
      file { $_db_dir:
        ensure  => 'absent',
        purge   => true,
        recurse => true,
        force   => true,
      }
      -> file { "${dconf::db_base_dir}/${name}":
        ensure => 'absent',
        force  => true,
        notify => Exec['dconf_update'],
      }
    }
    default: {
      warning("Unknown resource state for dconf database.\nReceived: ${ensure}\nExpected: 'present' OR 'absent'")
    }
  }
}
