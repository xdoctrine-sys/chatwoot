require 'rails_helper'

describe MetaComments::WebhookDispatcher do
  let(:enabled) { true }
  let(:secret) { 'app-secret' }
  let(:facebook_comment) { { item: 'comment', verb: 'add', comment_id: 'c1' } }
  let(:instagram_comment) { { id: 'c1', text: 'Hi' } }

  before do
    create(:installation_config, name: 'ENABLE_META_COMMENTS', value: enabled)
    create(:installation_config, name: 'FB_APP_SECRET', value: secret)
    GlobalConfig.clear_cache
  end

  after { GlobalConfig.clear_cache }

  def post_facebook(value)
    body = { object: 'page', entry: [{ id: 'page-1', changes: [{ field: 'feed', value: value }] }] }.to_json
    signature = "sha1=#{OpenSSL::HMAC.hexdigest('SHA1', secret, body)}"
    post '/bot', params: body, headers: { 'CONTENT_TYPE' => 'application/json', 'X-Hub-Signature' => signature }
  end

  def post_instagram(value)
    body = { object: 'instagram', entry: [{ id: 'ig-1', changes: [{ field: 'comments', value: value }] }] }.to_json
    signature = "sha256=#{OpenSSL::HMAC.hexdigest('SHA256', secret, body)}"
    post '/webhooks/instagram', params: body, headers: { 'CONTENT_TYPE' => 'application/json', 'X-Hub-Signature-256' => signature }
  end

  describe 'webhooks', type: :request do
    it 'queues new Facebook comments' do
      expect { post_facebook(facebook_comment) }
        .to have_enqueued_job(Webhooks::MetaCommentsJob).with('page', 'page-1', facebook_comment.stringify_keys)
    end

    it 'ignores edits, deletions and other activity on the page' do
      expect do
        post_facebook(facebook_comment.merge(verb: 'edited'))
        post_facebook(facebook_comment.merge(verb: 'remove'))
        post_facebook(item: 'reaction', verb: 'add')
      end.not_to have_enqueued_job(Webhooks::MetaCommentsJob)
    end

    it 'queues new Instagram comments' do
      expect { post_instagram(instagram_comment) }
        .to have_enqueued_job(Webhooks::MetaCommentsJob).with('instagram', 'ig-1', instagram_comment.stringify_keys)
      expect(response).to have_http_status(:success)
    end

    it 'does not treat an Instagram comment as a test message' do
      expect(Instagram::TestEventService).not_to receive(:new)

      perform_enqueued_jobs(only: Webhooks::InstagramEventsJob) { post_instagram(instagram_comment) }
    end

    context 'when comments are turned off' do
      let(:enabled) { false }

      it 'queues nothing' do
        expect do
          post_facebook(facebook_comment)
          post_instagram(instagram_comment)
        end.not_to have_enqueued_job(Webhooks::MetaCommentsJob)
      end
    end
  end
end
