class MetaComments::GraphClient
  BASE_URL = 'https://graph.facebook.com'.freeze
  TIMEOUT_SECONDS = 15

  pattr_initialize :channel

  def get(path, params)
    HTTParty.get(url(path), query: params.merge(credentials), timeout: TIMEOUT_SECONDS)
  end

  def post(path, params)
    HTTParty.post(url(path), body: params, query: credentials, timeout: TIMEOUT_SECONDS)
  end

  private

  def url(path)
    "#{BASE_URL}/#{GlobalConfigService.load('FACEBOOK_API_VERSION', 'v18.0')}/#{path}"
  end

  def credentials
    access_token = channel.page_access_token
    app_secret_proof = Facebook::Messenger::Configuration::AppSecretProofCalculator.call(
      GlobalConfigService.load('FB_APP_SECRET', '').to_s, access_token
    )
    { access_token: access_token, appsecret_proof: app_secret_proof }.compact
  end
end
