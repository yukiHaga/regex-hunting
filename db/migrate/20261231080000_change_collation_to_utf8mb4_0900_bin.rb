class ChangeCollationToUtf8mb40900Bin < ActiveRecord::Migration[8.1]
  def up
    convert_to('utf8mb4_0900_bin')
  end

  def down
    convert_to('utf8mb4_unicode_ci')
  end

  private

    # データベースの既定値も変え、今後作るテーブルにも同じ照合順序が使われるようにする
    def convert_to(collation)
      execute "ALTER DATABASE #{quote_table_name(connection.current_database)} CHARACTER SET utf8mb4 COLLATE #{collation}"
      tables.each do |table|
        execute "ALTER TABLE #{quote_table_name(table)} CONVERT TO CHARACTER SET utf8mb4 COLLATE #{collation}"
      end
    end
end
