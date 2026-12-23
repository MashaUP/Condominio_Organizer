class CreateTables < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :uname, null: false
      t.string :email, null: false, default: "", index: { unique: true }
      t.string :encrypted_password, null: false, default: ""
      t.string :reset_password_token, index: { unique: true }
      t.datetime :reset_password_sent_at
      t.datetime :remember_created_at
      t.boolean :is_admin, null: false, default: false
      # Account nato con Google: non ha una password sua.
      t.boolean :from_oauth, null: false, default: false
      t.string :google_uid, index: { unique: true }
      t.text :google_token
      t.text :google_refresh_token
      t.datetime :google_scade_il
      t.timestamps
    end

    create_table :condominios do |t|
      t.string :nome, null: false
      t.string :comune, null: false
      t.string :comune_chiave, null: false, index: true
      t.string :indirizzo, null: false
      t.float :latitude
      t.float :longitude
      t.string :flat_code, null: false, index: { unique: true }
      # La cartella Drive del condominio e l'amministratore nel cui Drive si trova.
      t.string :folder_id
      t.references :folder_owner, foreign_key: { to_table: :users, on_delete: :nullify }
      t.timestamps
    end

    create_table :condominos do |t|
      t.references :condominio, null: false, foreign_key: true, index: false
      t.references :user, null: false, foreign_key: true
      t.boolean :is_condo_admin, null: false, default: false
      t.string :folder_id
      t.string :permission_id
      t.timestamps
      t.index [ :condominio_id, :user_id ], unique: true
    end

    create_table :requests do |t|
      t.references :condominio, null: false, foreign_key: true, index: false
      t.references :user, null: false, foreign_key: true
      t.timestamps
      t.index [ :condominio_id, :user_id ], unique: true
    end

    create_table :posts do |t|
      t.references :condominio, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.text :body, null: false
      t.timestamps
    end

    create_table :comments do |t|
      t.references :post, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.text :body, null: false
      t.timestamps
    end

    create_table :events do |t|
      t.references :condominio, null: false, foreign_key: true
      # Chi l'ha creato: se c'è un evento su Google Calendar, è nel suo calendario.
      t.references :user, foreign_key: { on_delete: :nullify }
      t.string :titolo, null: false
      t.string :categoria, null: false
      t.datetime :start_time, null: false
      t.string :calendar_id
      t.timestamps
      t.index [ :condominio_id, :start_time ]
    end
  end
end
