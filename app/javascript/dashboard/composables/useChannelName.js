import { computed, toValue } from 'vue';
import { useI18n } from 'vue-i18n';
import { useMapGetter } from 'dashboard/composables/store';
import { INBOX_TYPES } from 'dashboard/helper/inbox';
import {
  getChannelInboxes,
  getMessagingChannel,
} from 'dashboard/helper/channelInbox';

const CHANNEL_DISPLAY = {
  [INBOX_TYPES.WHATSAPP]: {
    labelKey: 'INBOX_MGMT.CHANNELS.WHATSAPP',
    textClass: 'text-n-teal-11',
  },
  [INBOX_TYPES.FB]: {
    labelKey: 'INBOX_MGMT.CHANNELS.MESSENGER',
    textClass: 'text-n-blue-11',
  },
  [INBOX_TYPES.INSTAGRAM]: {
    labelKey: 'INBOX_MGMT.CHANNELS.INSTAGRAM',
    textClass: 'text-n-ruby-11',
  },
};

const DEFAULT_TEXT_CLASS = 'text-n-slate-11';

/**
 * Names an inbox after its messaging app (WhatsApp, Messenger, Instagram).
 * Inboxes that share an app keep their own names so they can be told apart.
 */
export function useChannelName(inbox) {
  const { t } = useI18n();
  const inboxes = useMapGetter('inboxes/getInboxes');

  const getChannelName = targetInbox => {
    const channel = getMessagingChannel(targetInbox);
    const display = CHANNEL_DISPLAY[channel];
    const inboxesOnChannel = inboxes.value
      .flatMap(getChannelInboxes)
      .filter(item => getMessagingChannel(item) === channel);

    if (!display || inboxesOnChannel.length > 1) return targetInbox?.name;
    return t(display.labelKey);
  };

  const channelName = computed(() => getChannelName(toValue(inbox)));
  const channelTextClass = computed(
    () =>
      CHANNEL_DISPLAY[getMessagingChannel(toValue(inbox))]?.textClass ??
      DEFAULT_TEXT_CLASS
  );

  return { channelName, channelTextClass, getChannelName };
}
