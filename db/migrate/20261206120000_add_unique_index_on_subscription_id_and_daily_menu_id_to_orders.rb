class AddUniqueIndexOnSubscriptionIdAndDailyMenuIdToOrders < ActiveRecord::Migration[8.1]
  def change
    remove_index :orders, :subscription_id
    add_index :orders, %i[subscription_id daily_menu_id], unique: true
  end
end
