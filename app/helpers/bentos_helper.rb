module BentosHelper
  def bento_type_options
    Bento.bento_types.keys.map { [Bento.human_enum_name(:bento_type, it), it] }
  end

  def bento_thumbnail_tag(bento, size:)
    if bento_image_displayable?(bento)
      image_tag bento.image.variant(:thumb), alt: bento.name, width: size, height: size, class: 'rounded object-fit-cover'
    else
      bento_image_placeholder(size)
    end
  end

  def bento_full_image_tag(bento, width:)
    if bento_image_displayable?(bento)
      image_tag bento.image.variant(:full), alt: bento.name, width:, class: 'rounded img-fluid'
    else
      bento_image_placeholder(width)
    end
  end

  def bento_sale_badge(bento)
    if bento.on_sale?
      tag.span '販売中', class: 'badge text-bg-success'
    else
      tag.span '非販売', class: 'badge text-bg-secondary'
    end
  end

  def rating_stars(rating)
    tag.span(('★' * rating) + ('☆' * (5 - rating)), class: 'text-warning', aria: { label: "5段階中#{rating}" })
  end

  def average_rating_label(bento)
    average_rating = bento.average_rating
    return '評価はまだありません' if average_rating.nil?

    safe_join([
      tag.span('平均評価', class: 'visually-hidden'),
      tag.span('★', class: 'text-warning', aria: { hidden: true }),
      "#{number_with_precision(average_rating, precision: 1)} (#{bento.reviews.size})",
    ])
  end

  private

  # NOTE: 検証エラーで再表示したフォームでは、保存されていない画像が添付されたままになり、variant の URL を作れない
  def bento_image_displayable?(bento)
    bento.image.attached? && bento.image.persisted?
  end

  def bento_image_placeholder(size)
    tag.div '画像なし', class: 'rounded bg-body-secondary text-body-secondary small d-flex align-items-center justify-content-center',
                    style: "width: #{size}px; height: #{size}px;"
  end
end
