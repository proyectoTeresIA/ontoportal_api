require 'ontologies_linked_data/serializers/json'

# HTML and JSONP both embed the output of this serializer.
module PublicApiUrls
  def serialize(object, options = {})
    json = super
    public_base = ENV['EXTERNAL_API_URL'].to_s.strip.sub(%r{/+\z}, '')
    replacements = {}
    unless public_base.empty?
      # The portal's Ruby client derives its model types from its transport URL.
      # Use only configured addresses, never an arbitrary request Host as a link base.
      service_base = ENV['API_URL'].to_s.strip.sub(%r{/+\z}, '')
      target = public_base
      if !service_base.empty? && options[:request]&.base_url == service_base && service_base != public_base
        target = service_base
      end
      [LinkedData.settings.rest_url_prefix, LinkedData.settings.id_url_prefix, public_base].each do |prefix|
        next if prefix.to_s.empty?
        source = prefix.sub(%r{/+\z}, '') + '/'
        replacements[source] = target + '/' unless source == target + '/'
      end
    end

    # The upstream UI link builder prepends http:// even to a fully qualified UI host.
    ui_base = LinkedData.settings.ui_host.to_s.sub(%r{/+\z}, '')
    if ui_base.match?(%r{\Ahttps?://})
      replacements["http://#{ui_base}/"] = ui_base + '/'
    end
    return json unless replacements.any? { |source, _| json.include?(source) }

    MultiJson.dump(replace_resource_urls(MultiJson.load(json), replacements))
  end

  private

  def replace_resource_urls(value, replacements)
    case value
    when Hash
      value.transform_values! { |item| replace_resource_urls(item, replacements) }
    when Array
      value.map! { |item| replace_resource_urls(item, replacements) }
    when String
      source = replacements.keys.find { |prefix| value.start_with?(prefix) }
      source && !value.match?(/\s/) ? replacements[source] + value.delete_prefix(source) : value
    else
      value
    end
  end
end

LinkedData::Serializers::JSON.singleton_class.prepend(PublicApiUrls)
