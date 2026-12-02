namespace :redmine do
  namespace :plugins do
    namespace :redmine_testcase_management do
      desc 'Adopt installation records created by the legacy plugin id (testcase_management)'
      task :adopt_legacy_id => :environment do
        legacy_id = 'testcase_management'
        current_id = 'redmine_testcase_management'
        connection = ActiveRecord::Base.connection

        # Migration versions are stored as "<version>-<plugin id>".
        legacy_versions = connection.select_values(
          "SELECT version FROM #{connection.quote_table_name('schema_migrations')} " \
          "WHERE version LIKE #{connection.quote("%-#{legacy_id}")}"
        )

        if legacy_versions.empty?
          puts "Nothing to adopt: no schema_migrations rows for '#{legacy_id}'."
        else
          connection.execute(
            "UPDATE #{connection.quote_table_name('schema_migrations')} " \
            "SET version = REPLACE(version, #{connection.quote("-#{legacy_id}")}, " \
            "#{connection.quote("-#{current_id}")}) " \
            "WHERE version LIKE #{connection.quote("%-#{legacy_id}")}"
          )
          puts "Adopted #{legacy_versions.size} migration row(s) from '#{legacy_id}'."
        end

        # Plugin settings are stored as a serialized (YAML) row named after the
        # plugin. The legacy name is not a known setting any more, so the raw
        # value is copied verbatim to preserve its serialization.
        settings_table = connection.quote_table_name('settings')
        legacy_name = "plugin_#{legacy_id}"
        current_name = "plugin_#{current_id}"
        legacy_value = connection.select_value(
          "SELECT value FROM #{settings_table} WHERE name = #{connection.quote(legacy_name)}"
        )
        if legacy_value.nil?
          puts "No legacy plugin settings found."
        elsif connection.select_value(
          "SELECT 1 FROM #{settings_table} WHERE name = #{connection.quote(current_name)}"
        )
          puts "Settings for '#{current_name}' already exist; legacy settings left untouched."
        else
          connection.execute(
            "INSERT INTO #{settings_table} (name, value, updated_on) VALUES (" \
            "#{connection.quote(current_name)}, #{connection.quote(legacy_value)}, " \
            "#{connection.quote(Time.zone.now)})"
          )
          Setting.clear_cache if Setting.respond_to?(:clear_cache)
          puts "Copied plugin settings from '#{legacy_name}' to '#{current_name}'."
        end

        # The project module keeps its historical id, so enabled projects need
        # no migration. Mention it so nobody looks for it.
        enabled = EnabledModule.where(:name => legacy_id).count
        puts "Project module '#{legacy_id}' is unchanged and still enabled on #{enabled} project(s)."

        puts "Done. Run: rake redmine:plugins:migrate NAME=#{current_id} (it should report 0 migrations)."
      end
    end
  end
end
