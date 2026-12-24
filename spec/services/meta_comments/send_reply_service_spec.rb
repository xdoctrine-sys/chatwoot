require 'rails_helper'

describe MetaComments::SendReplyService do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account) }
  let(:channel) { create(:channel_instagram_fb_page, account: account) }
  let(:inbox) { create(:inbox, channel: channel, account: account) }
  let(:type) { 'facebook_comment' }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, additional_attributes: { type: type }) }
  let(:comment_url) { %r{graph\.facebook\.com/v[\d.]+/c\d/} }
  let(:json) { { 'Content-Type' => 'application/json' } }

  before do
    create(:installation_config, name: 'ENABLE_META_COMMENTS', value: true)
    GlobalConfig.clear_cache
    create(:message, message_type: :incoming, account: account, inbox: inbox, conversation: conversation, source_id: 'c1')
    create(:message, message_type: :incoming, account: account, inbox: inbox, conversation: conversation, source_id: 'c2')
    stub_request(:post, /graph\.facebook\.com/).to_return(body: { id: 'reply-1' }.to_json, headers: json)
  end

  after { GlobalConfig.clear_cache }

  def send_reply(attributes = {})
    message = create(:message, { message_type: :outgoing, account: account, inbox: inbox, conversation: conversation,
                                 sender: agent, content: 'Yes, 900 QAR' }.merge(attributes))
    described_class.new(message: message).perform
    message.reload
  end

  it 'publishes the reply under the latest Facebook comment' do
    message = send_reply

    expect(a_request(:post, %r{/v[\d.]+/c2/comments\?.*access_token=#{channel.page_access_token}})
      .with(body: 'message=Yes%2C%20900%20QAR')).to have_been_made.once
    expect(message).to have_attributes(source_id: 'reply-1', status: 'sent')
  end

  it 'publishes under the comment the agent answers' do
    send_reply(content_attributes: { in_reply_to: conversation.messages.find_by(source_id: 'c1').id })

    expect(a_request(:post, %r{/c1/comments})).to have_been_made.once
  end

  context 'with an Instagram comment' do
    let(:type) { 'instagram_comment' }

    it 'uses the Instagram replies endpoint' do
      send_reply

      expect(a_request(:post, %r{/c2/replies})).to have_been_made.once
    end
  end

  it 'never publishes a message that no person wrote' do
    automation = build(:message, message_type: :outgoing, account: account, inbox: inbox, conversation: conversation)
    automation.update!(sender: nil)
    bot_message = create(:message, message_type: :outgoing, account: account, inbox: inbox, conversation: conversation, sender: create(:agent_bot))

    [automation, bot_message].each do |message|
      described_class.new(message: message).perform
      expect(message.reload).to have_attributes(status: 'failed', external_error: I18n.t('errors.meta_comments.automatic_message'))
    end

    expect(a_request(:post, comment_url)).not_to have_been_made
  end

  it 'does not publish private notes' do
    send_reply(private: true)

    expect(a_request(:post, comment_url)).not_to have_been_made
  end

  it 'refuses attachments' do
    message = build(:message, message_type: :outgoing, account: account, inbox: inbox, conversation: conversation, sender: agent)
    message.attachments.new(account_id: account.id, file_type: :image)
           .file.attach(io: Rails.root.join('spec/assets/avatar.png').open, filename: 'avatar.png', content_type: 'image/png')
    message.save!

    described_class.new(message: message).perform

    expect(message.reload.external_error).to eq(I18n.t('errors.meta_comments.attachments'))
    expect(a_request(:post, comment_url)).not_to have_been_made
  end

  it 'publishes nothing once comments are turned off' do
    InstallationConfig.find_by(name: 'ENABLE_META_COMMENTS').update!(value: false)

    expect(send_reply.external_error).to eq(I18n.t('errors.meta_comments.disabled'))
    expect(a_request(:post, comment_url)).not_to have_been_made
  end

  it 'shows the error Meta returns' do
    stub_request(:post, /graph\.facebook\.com/)
      .to_return(status: 400, body: { error: { code: 200, message: 'Permissions error' } }.to_json, headers: json)

    expect(send_reply).to have_attributes(status: 'failed', external_error: '200 - Permissions error')
  end

  it 'marks the reply as failed when Meta does not answer' do
    stub_request(:post, /graph\.facebook\.com/).to_timeout

    expect(send_reply.status).to eq('failed')
  end
end
