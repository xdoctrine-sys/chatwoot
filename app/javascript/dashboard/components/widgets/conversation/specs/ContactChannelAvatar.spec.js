import { mount } from '@vue/test-utils';
import ContactChannelAvatar from '../ContactChannelAvatar.vue';

vi.mock('vue-i18n', () => ({ useI18n: () => ({ t: key => key }) }));

const mountAvatar = inbox =>
  mount(ContactChannelAvatar, {
    props: {
      contact: {
        name: 'Jane Doe',
        thumbnail: '',
        availability_status: 'online',
      },
      inbox,
    },
  });

describe('ContactChannelAvatar', () => {
  it('shows the brand icon for a messaging app', () => {
    const badge = mountAvatar({ channel_type: 'Channel::Whatsapp' }).find(
      '[data-test-id="channel-badge"]'
    );

    expect(badge.html()).toContain('i-logos-whatsapp-icon');
  });

  it('keeps the availability dot for channels without a brand icon', () => {
    const wrapper = mountAvatar({ channel_type: 'Channel::WebWidget' });

    expect(wrapper.find('[data-test-id="channel-badge"]').exists()).toBe(false);
    expect(wrapper.find('.bg-n-teal-10').exists()).toBe(true);
  });
});
