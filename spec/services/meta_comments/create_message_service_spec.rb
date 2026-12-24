require 'rails_helper'

describe MetaComments::CreateMessageService do
  let(:account) { create(:account) }
  let(:channel) { create(:channel_instagram_fb_page, account: account, page_id: 'page-1', instagram_id: 'ig-1') }
  let!(:inbox) { create(:inbox, channel: channel, account: account, greeting_enabled: true, greeting_message: 'Hello') }

  def receive_facebook_comment(overrides = {})
    value = {
      'item' => 'comment', 'verb' => 'add', 'comment_id' => 'post-1_c1', 'post_id' => 'post-1', 'parent_id' => 'post-1',
      'from' => { 'id' => 'person-1', 'name' => 'Sara' }, 'message' => 'How much is it?',
      'post' => { 'permalink_url' => 'https://www.facebook.com/darestate/posts/1' }
    }.merge(overrides)
    described_class.new(MetaComments::FacebookComment.new('page-1', value)).perform
  end

  def receive_instagram_comment(overrides = {})
    value = {
      'id' => 'c1', 'from' => { 'id' => 'person-1', 'username' => 'sara' }, 'text' => 'Is it available?', 'media' => { 'id' => 'media-1' }
    }.merge(overrides)
    described_class.new(MetaComments::InstagramComment.new('ig-1', value)).perform
  end

  context 'with a Facebook comment' do
    it 'opens a conversation linked to the post' do
      receive_facebook_comment

      conversation = inbox.conversations.sole
      expect(conversation.additional_attributes).to eq(
        'type' => 'facebook_comment', 'comment_post_id' => 'post-1', 'referer' => 'https://www.facebook.com/darestate/posts/1'
      )
      expect(conversation.contact.name).to eq('Sara')
      expect(conversation.messages.incoming.sole).to have_attributes(content: 'How much is it?', source_id: 'post-1_c1')
    end

    it 'ignores a comment that was already stored' do
      2.times { receive_facebook_comment }

      expect(inbox.messages.incoming.count).to eq(1)
    end

    it 'keeps one conversation per person and post' do
      receive_facebook_comment
      receive_facebook_comment('comment_id' => 'post-1_c2')
      receive_facebook_comment('comment_id' => 'post-2_c3', 'post_id' => 'post-2', 'parent_id' => 'post-2')
      receive_facebook_comment('comment_id' => 'post-1_c4', 'from' => { 'id' => 'person-2', 'name' => 'Ali' })

      expect(inbox.conversations.order(:id).map { |conversation| conversation.messages.incoming.count }).to eq([2, 1, 1])
    end

    it 'does not mix the comment with the direct messages of the same person' do
      contact_inbox = create(:contact_inbox, inbox: inbox, contact: create(:contact, account: account), source_id: 'person-1')
      direct = create(:conversation, account: account, inbox: inbox, contact: contact_inbox.contact, contact_inbox: contact_inbox)

      receive_facebook_comment

      expect(direct.messages.count).to eq(0)
      expect(contact_inbox.conversations.count).to eq(2)
    end

    it 'adds a reply written on Facebook to the conversation of the comment it answers' do
      receive_facebook_comment
      receive_facebook_comment('comment_id' => 'post-1_c2', 'parent_id' => 'post-1_c1', 'from' => { 'id' => 'page-1' }, 'message' => '900 QAR')

      reply = inbox.conversations.sole.messages.outgoing.sole
      expect(reply).to have_attributes(content: '900 QAR', source_id: 'post-1_c2', sender: nil, status: 'delivered')
      expect(reply.content_attributes['external_echo']).to be(true)
    end

    it "ignores the page's own comment on its post" do
      receive_facebook_comment('from' => { 'id' => 'page-1' })

      expect(inbox.conversations).to be_empty
    end

    it 'shows a placeholder for a comment without text' do
      receive_facebook_comment('message' => nil)

      expect(inbox.messages.incoming.sole.content).to eq(I18n.t('conversations.messages.comment_without_text'))
    end

    it 'never hands the conversation to a bot' do
      create(:agent_bot_inbox, inbox: inbox, agent_bot: create(:agent_bot))

      receive_facebook_comment

      expect(inbox.conversations.sole).to have_attributes(status: 'open', ai_assignee: nil)
    end

    it 'sends no greeting' do
      perform_enqueued_jobs { receive_facebook_comment }

      expect(inbox.messages.template).to be_empty
    end
  end

  context 'with an Instagram comment' do
    let(:media_url) { %r{graph\.facebook\.com/v[\d.]+/media-1} }

    it 'opens a conversation with the link of the post' do
      stub_request(:get, media_url).to_return(
        body: { permalink: 'https://www.instagram.com/p/abc/' }.to_json, headers: { 'Content-Type' => 'application/json' }
      )

      receive_instagram_comment

      conversation = inbox.conversations.sole
      expect(conversation.additional_attributes).to eq(
        'type' => 'instagram_comment', 'comment_post_id' => 'media-1', 'referer' => 'https://www.instagram.com/p/abc/'
      )
      expect(conversation.contact.name).to eq('sara')
      expect(conversation.messages.incoming.sole).to have_attributes(content: 'Is it available?', source_id: 'c1')
    end

    it 'keeps the comment when the link cannot be loaded' do
      stub_request(:get, media_url).to_timeout

      receive_instagram_comment

      expect(inbox.messages.incoming.sole.content).to eq('Is it available?')
    end

    it 'reads the comment id under either documented name' do
      stub_request(:get, media_url).to_return(status: 400)

      receive_instagram_comment('id' => nil, 'comment_id' => 'c9')

      expect(inbox.messages.incoming.sole.source_id).to eq('c9')
    end

    it "ignores the account's own comment" do
      receive_instagram_comment('from' => { 'id' => 'scoped-1' }, 'self_ig_scoped_id' => 'scoped-1')

      expect(inbox.conversations).to be_empty
    end
  end
end
