class CreateTables < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :name, null: false, index: { unique: true }
      t.string :password_digest, null: false
      t.timestamps
    end

    create_table :sites do |t|
      t.string :name, null: false, index: { unique: true }
      t.string :postcode, null: false
      t.string :area
      t.timestamps
    end

    create_table :outlets do |t|
      t.references :site, null: false, foreign_key: true
      t.string :name, null: false
      t.string :water, null: false
      t.string :sensor_code, index: { unique: true }
      # Copied from the newest reading, so lists don't have to search every reading.
      t.decimal :last_celsius, precision: 4, scale: 1
      t.datetime :last_checked_at
      t.timestamps
      t.check_constraint "water IN ('hot', 'cold')", name: "outlets_water"
      t.index [ :site_id, :name ], unique: true
    end

    create_table :readings do |t|
      t.references :outlet, null: false, foreign_key: true, index: false
      t.references :user, foreign_key: true # Empty for a sensor.
      t.decimal :celsius, precision: 4, scale: 1, null: false
      t.datetime :taken_at, null: false
      t.string :external_id, index: { unique: true } # Stops a sensor reading being saved twice.
      t.datetime :created_at, null: false
      t.index [ :outlet_id, :taken_at ]
    end

    create_table :problems do |t|
      t.references :outlet, null: false, foreign_key: true, index: false
      t.references :reading, null: false, foreign_key: true
      t.string :repair_note
      t.references :repaired_by, foreign_key: { to_table: :users }
      t.datetime :repaired_at
      t.datetime :closed_at
      t.timestamps
      # An outlet can have many old problems, but only one that isn't closed.
      t.index :outlet_id, unique: true, where: "closed_at IS NULL", name: "one_open_problem_per_outlet"
      t.index [ :outlet_id, :created_at ]
    end
  end
end
