import { INBOX_TYPES, TWILIO_CHANNEL_MEDIUM } from 'dashboard/helper/inbox';

const INSTAGRAM_COMMENT_TYPE = 'instagram_comment';
const INSTAGRAM_CONVERSATION_TYPES = [
  'instagram_direct_message',
  INSTAGRAM_COMMENT_TYPE,
];
const PUBLIC_COMMENT_TYPES = ['facebook_comment', INSTAGRAM_COMMENT_TYPE];

// Values accepted by the `messaging_app` conversation filter.
export const MESSAGING_APPS = {
  INSTAGRAM: 'instagram',
  MESSENGER: 'messenger',
};

const asInstagram = inbox => ({
  ...inbox,
  channel_type: INBOX_TYPES.INSTAGRAM,
});

const isFacebookInboxWithInstagram = inbox =>
  inbox?.channel_type === INBOX_TYPES.FB && !!inbox.instagram_id;

export const isInstagramConversation = conversation =>
  INSTAGRAM_CONVERSATION_TYPES.includes(
    conversation?.additional_attributes?.type
  );

/** Replies in these conversations are published under the post. */
export const isPublicCommentConversation = conversation =>
  PUBLIC_COMMENT_TYPES.includes(conversation?.additional_attributes?.type);

/**
 * A Facebook page linked to an Instagram account receives both Messenger and
 * Instagram messages in one inbox. Returns one entry per messaging app.
 */
export const getChannelInboxes = inbox =>
  isFacebookInboxWithInstagram(inbox) ? [inbox, asInstagram(inbox)] : [inbox];

/** Returns the inbox typed after the messaging app the conversation came from. */
export const getConversationInbox = (inbox, conversation) =>
  inbox?.channel_type === INBOX_TYPES.FB &&
  isInstagramConversation(conversation)
    ? asInstagram(inbox)
    : inbox;

export const getMessagingChannel = inbox => {
  const isTwilioWhatsapp =
    inbox?.channel_type === INBOX_TYPES.TWILIO &&
    inbox.medium === TWILIO_CHANNEL_MEDIUM.WHATSAPP;
  return isTwilioWhatsapp ? INBOX_TYPES.WHATSAPP : inbox?.channel_type;
};

/** Lists the channels that conversations can be filtered by. */
export const getChannelFilters = inboxes =>
  inboxes.flatMap(inbox => {
    const channelInboxes = getChannelInboxes(inbox);
    const sharesInbox = channelInboxes.length > 1;

    return channelInboxes.map(channelInbox => {
      const app =
        channelInbox.channel_type === INBOX_TYPES.INSTAGRAM
          ? MESSAGING_APPS.INSTAGRAM
          : MESSAGING_APPS.MESSENGER;
      return {
        key: `${inbox.id}-${channelInbox.channel_type}`,
        inbox: channelInbox,
        messagingApp: sharesInbox ? app : undefined,
      };
    });
  });
