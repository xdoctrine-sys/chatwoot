import { ref } from 'vue';
import { useMapGetter } from 'dashboard/composables/store';
import { useChannelName } from '../useChannelName';

vi.mock('dashboard/composables/store', () => ({ useMapGetter: vi.fn() }));
vi.mock('vue-i18n', () => ({
  useI18n: () => ({ t: key => key.split('.').pop() }),
}));

const messenger = {
  id: 1,
  name: 'Dar Estate',
  channel_type: 'Channel::FacebookPage',
};
const whatsapp = {
  id: 2,
  name: 'Support line',
  channel_type: 'Channel::Whatsapp',
};
const website = {
  id: 3,
  name: 'Website chat',
  channel_type: 'Channel::WebWidget',
};

const setInboxes = inboxes => useMapGetter.mockReturnValue(ref(inboxes));

describe('useChannelName', () => {
  it('names an inbox after its messaging app', () => {
    setInboxes([messenger, whatsapp]);

    expect(useChannelName(messenger).channelName.value).toBe('MESSENGER');
    expect(useChannelName(whatsapp).channelName.value).toBe('WHATSAPP');
  });

  it('keeps the inbox names when several inboxes share an app', () => {
    const twilioWhatsapp = {
      id: 4,
      name: 'Sales line',
      channel_type: 'Channel::TwilioSms',
      medium: 'whatsapp',
    };
    setInboxes([messenger, whatsapp, twilioWhatsapp]);

    expect(useChannelName(whatsapp).channelName.value).toBe('Support line');
    expect(useChannelName(twilioWhatsapp).channelName.value).toBe('Sales line');
    expect(useChannelName(messenger).channelName.value).toBe('MESSENGER');
  });

  it('keeps the inbox name and neutral color for other channels', () => {
    setInboxes([messenger, website]);
    const { channelName, channelTextClass } = useChannelName(website);

    expect(channelName.value).toBe('Website chat');
    expect(channelTextClass.value).toBe('text-n-slate-11');
  });
});
