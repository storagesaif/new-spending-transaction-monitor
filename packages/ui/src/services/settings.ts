import { apiClient } from './apiClient';
import type { SMTPConfig, SMSSettings, SMSSettingsUpdate } from '../schemas/settings';

/**
 * Settings service for managing SMTP and SMS configuration
 */
export const settingsService = {
  /**
   * Get SMTP configuration settings (read-only)
   * Returns current SMTP config without sensitive data
   */
  async getSmtpSettings(): Promise<SMTPConfig> {
    const response = await apiClient.get<SMTPConfig>('/settings/smtp');
    return response.data;
  },

  /**
   * Get SMS settings for the current user
   * Returns user's SMS preferences and Twilio configuration status
   */
  async getSmsSettings(): Promise<SMSSettings> {
    const response = await apiClient.get<SMSSettings>('/settings/sms');
    return response.data;
  },

  /**
   * Update SMS settings for the current user
   * @param settings - SMS settings to update
   * @returns Updated SMS settings
   */
  async updateSmsSettings(settings: SMSSettingsUpdate): Promise<SMSSettings> {
    const response = await apiClient.put<SMSSettings>('/settings/sms', settings);
    return response.data;
  },
};
