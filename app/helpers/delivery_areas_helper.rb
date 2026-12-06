module DeliveryAreasHelper
  def formatted_postal_code(postal_code)
    "〒#{postal_code[0, 3]}-#{postal_code[3, 4]}"
  end
end
