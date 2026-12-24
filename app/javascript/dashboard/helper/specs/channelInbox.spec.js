import {
  getChannelFilters,
  getChannelInboxes,
  getConversationInbox,
  isPublicCommentConversation,
} from '../channelInbox';

const messenger = { id: 1, channel_type: 'Channel::FacebookPage' };
const pageWithInstagram = { ...messenger, instagram_id: '178' };
const whatsapp = { id: 2, channel_type: 'Channel::Whatsapp' };
const instagramConversation = {
  additional_attributes: { type: 'instagram_direct_message' },
};

describe('channelInbox', () => {
  it('splits a Facebook page linked to Instagram into two channels', () => {
    expect(
      getChannelInboxes(pageWithInstagram).map(inbox => inbox.channel_type)
    ).toEqual(['Channel::FacebookPage', 'Channel::Instagram']);
    expect(getChannelInboxes(messenger)).toEqual([messenger]);
  });

  it('types the inbox after the app the conversation came from', () => {
    expect(
      getConversationInbox(pageWithInstagram, instagramConversation)
    ).toEqual({ ...pageWithInstagram, channel_type: 'Channel::Instagram' });
    expect(
      getConversationInbox(pageWithInstagram, { additional_attributes: {} })
    ).toBe(pageWithInstagram);
  });

  it('shows an Instagram comment as Instagram and marks it public', () => {
    const comment = { additional_attributes: { type: 'instagram_comment' } };

    expect(getConversationInbox(pageWithInstagram, comment).channel_type).toBe(
      'Channel::Instagram'
    );
    expect(isPublicCommentConversation(comment)).toBe(true);
    expect(isPublicCommentConversation(instagramConversation)).toBe(false);
  });

  it('keeps a Facebook comment on the page and marks it public', () => {
    const comment = { additional_attributes: { type: 'facebook_comment' } };

    expect(getConversationInbox(pageWithInstagram, comment)).toBe(
      pageWithInstagram
    );
    expect(isPublicCommentConversation(comment)).toBe(true);
  });

  it('sends a messaging app only for inboxes that hold two apps', () => {
    const filters = getChannelFilters([pageWithInstagram, whatsapp]);

    expect(
      filters.map(({ inbox, messagingApp }) => [inbox.id, messagingApp])
    ).toEqual([
      [1, 'messenger'],
      [1, 'instagram'],
      [2, undefined],
    ]);
    expect(new Set(filters.map(({ key }) => key)).size).toBe(3);
  });
});
