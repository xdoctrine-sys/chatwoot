require 'rails_helper'

describe Webhooks::MetaCommentsJob do
  let(:channel) { create(:channel_instagram_fb_page, page_id: 'page-1') }
  let!(:inbox) { create(:inbox, channel: channel, account: channel.account) }

  it 'stores the comment on the page that received it' do
    described_class.perform_now(
      'page', 'page-1', { 'comment_id' => 'c1', 'post_id' => 'p1', 'from' => { 'id' => '7', 'name' => 'Sara' }, 'message' => 'Hi' }
    )

    expect(inbox.messages.incoming.sole.content).to eq('Hi')
  end

  it 'ignores a page that is not connected' do
    expect { described_class.perform_now('page', 'unknown', { 'comment_id' => 'c1', 'from' => { 'id' => '7' } }) }
      .not_to change(Message, :count)
  end
end
