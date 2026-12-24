<script setup>
import { toRef } from 'vue';
import Avatar from 'next/avatar/Avatar.vue';
import ChannelIcon from 'next/icon/ChannelIcon.vue';
import { useChannelBrandIcon } from 'next/icon/provider';

const props = defineProps({
  contact: { type: Object, required: true },
  inbox: { type: Object, default: () => ({}) },
});

const AVATAR_SIZE = 32;

const brandIcon = useChannelBrandIcon(toRef(props, 'inbox'));
</script>

<template>
  <Avatar
    :name="contact.name"
    :src="contact.thumbnail"
    :size="AVATAR_SIZE"
    :status="contact.availability_status"
    hide-offline-status
  >
    <template v-if="brandIcon" #badge>
      <span
        class="absolute z-20 -bottom-1.5 -end-1.5 grid place-content-center size-[1.125rem] rounded-full bg-n-surface-1"
        data-test-id="channel-badge"
      >
        <ChannelIcon :inbox="inbox" use-brand-icon class="size-3.5" />
      </span>
    </template>
    <template v-if="$slots.overlay" #overlay="slotProps">
      <slot name="overlay" v-bind="slotProps" />
    </template>
  </Avatar>
</template>
