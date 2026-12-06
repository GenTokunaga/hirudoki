module ReviewsHelper
  def rating_stars(rating)
    tag.span(stars_text(rating), class: 'text-warning', aria: { label: "#{Review::RATING_RANGE.max}段階中#{rating}" })
  end

  def rating_options
    Review::RATING_RANGE.reverse_each.map { ["#{stars_text(it)}（#{it}）", it] }
  end

  private

  def stars_text(rating)
    ('★' * rating) + ('☆' * (Review::RATING_RANGE.max - rating))
  end
end
