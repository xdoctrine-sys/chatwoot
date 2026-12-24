import { mount } from '@vue/test-utils';
import { ref } from 'vue';
import { getChannelFilters } from 'dashboard/helper/channelInbox';
import ChannelFilterTabs from '../ChannelFilterTabs.vue';

const inboxes = [
  {
    id: 1,
    name: 'Dar Estate',
    channel_type: 'Channel::FacebookPage',
    instagram_id: '178',
  },
  { id: 2, name: 'Support line', channel_type: 'Channel::Whatsapp' },
];

vi.mock('dashboard/composables/store', () => ({
  useMapGetter: () => ref(inboxes),
}));
vi.mock('vue-i18n', () => ({
  useI18n: () => ({ t: key => key.split('.').pop() }),
}));

const channels = getChannelFilters(inboxes);

const mountTabs = activeKey =>
  mount(ChannelFilterTabs, {
    props: { channels, activeKey },
    global: { mocks: { $t: key => key }, stubs: { ChannelIcon: true } },
  });

describe('ChannelFilterTabs', () => {
  it('lists Messenger and Instagram separately for a shared inbox', () => {
    const labels = mountTabs()
      .findAll('button')
      .map(button => button.text());

    expect(labels).toEqual([
      'CHAT_LIST.FILTER_ALL',
      'MESSENGER',
      'INSTAGRAM',
      'WHATSAPP',
    ]);
  });

  it('marks the active channel and emits only when the channel changes', async () => {
    const wrapper = mountTabs(channels[1].key);
    const [all, , instagram, whatsapp] = wrapper.findAll('button');

    expect(instagram.attributes('aria-pressed')).toBe('true');
    expect(all.attributes('aria-pressed')).toBe('false');

    await instagram.trigger('click');
    await whatsapp.trigger('click');
    await all.trigger('click');

    expect(wrapper.emitted('change')).toEqual([[channels[2].key], ['']]);
  });
});
