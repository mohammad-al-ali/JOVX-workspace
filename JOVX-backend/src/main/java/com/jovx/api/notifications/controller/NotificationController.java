package com.jovx.api.notifications.controller;

import com.jovx.api.notifications.dto.NotificationDtos.*;
import com.jovx.api.notifications.service.AdminMessageService;
import com.jovx.api.notifications.service.NotificationService;
import com.jovx.api.notifications.service.PushSettingsService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.Valid;
import java.util.*;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

@RestController
@Profile("local-postgres")
public class NotificationController {
  private static final String RECEIVER = "hasRole('MEMBER') or hasRole('PARTNER') or hasRole('FAMILY_MEMBER') or hasRole('SUPER_ADMIN')"
      + " or hasRole('ADMIN')";
  private final NotificationService notifications;
  private final AdminMessageService messages;
  private final PushSettingsService pushSettings;

  public NotificationController(NotificationService notifications, AdminMessageService messages,
      PushSettingsService pushSettings) {
    this.notifications = notifications; this.messages = messages; this.pushSettings = pushSettings;
  }

  @PutMapping("/api/v1/devices/token")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(RECEIVER)
  public void registerDevice(JwtAuthenticationToken a, @Valid @RequestBody DeviceRequest body) {
    notifications.registerDevice(id(a), sid(a), role(a), body);
  }

  @PostMapping("/api/v1/devices/token/removal")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(RECEIVER)
  public void forgetDevice(JwtAuthenticationToken a, @Valid @RequestBody DeviceRemoval body) {
    notifications.forgetDevice(id(a), sid(a), role(a), body.token());
  }

  @PutMapping("/api/v1/notifications/language")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(RECEIVER)
  @Operation(summary = "Set the language the account's notifications are written in",
      description = "ar, en or ku. Applies to notifications raised from now on; an account that never set it gets"
          + " Arabic. 400 INVALID_REQUEST for anything else.")
  public void saveLanguage(JwtAuthenticationToken a, @Valid @RequestBody LanguageRequest body) {
    notifications.saveLanguage(id(a), sid(a), role(a), body.language());
  }

  @GetMapping("/api/v1/notifications")
  @PreAuthorize(RECEIVER)
  public InboxView inbox(
      JwtAuthenticationToken a, @RequestParam(defaultValue = "0") int offset, @RequestParam(defaultValue = "30") int limit) {
    return notifications.inbox(id(a), sid(a), role(a), offset, limit);
  }

  @GetMapping("/api/v1/notifications/weekly")
  @PreAuthorize(RECEIVER)
  @Operation(summary = "One week of the inbox, newest first, with the unread counts",
      description = "A week runs from Saturday 00:00 to the next Saturday in Asia/Damascus; weekOffset 0 is the"
          + " current one, up to 5200 weeks back. limit is 1 to 100. While hasMore is true pass nextBeforeCreatedAt"
          + " and nextBeforeId, unchanged, as beforeCreatedAt and beforeId with the same weekOffset. weekOffset"
          + " counts from the current week: once Saturday 00:00 passes between two pages the cursor is outside the"
          + " week it now names and answers INVALID_CURSOR, so start again at the first page. unread covers"
          + " every week. Reading marks nothing. 400 INVALID_WEEK for a weekOffset outside 0 to 5200;"
          + " INVALID_CURSOR when only one cursor part is given, one is malformed or the time is outside the week.")
  public WeeklyInboxView weeklyInbox(
      JwtAuthenticationToken a,
      @RequestParam(defaultValue = "0") int weekOffset,
      @Parameter(description = "nextBeforeCreatedAt of the previous page", schema = @Schema(type = "string"))
      @RequestParam(required = false) String beforeCreatedAt,
      @Parameter(description = "nextBeforeId of the previous page",
          schema = @Schema(type = "string", format = "uuid"))
      @RequestParam(required = false) String beforeId,
      @RequestParam(defaultValue = "30") int limit) {
    return notifications.weekly(id(a), sid(a), role(a), weekOffset, beforeCreatedAt, beforeId, limit);
  }

  @GetMapping("/api/v1/notifications/settings")
  @PreAuthorize("hasRole('MEMBER')")
  @Operation(summary = "The member's push switches per category and quiet hours",
      description = "Before the first save every category is on and quiet hours are off (22:00 to 08:00).")
  public PushSettingsBody readPushSettings(JwtAuthenticationToken a) {
    return pushSettings.read(id(a), sid(a));
  }

  @PutMapping("/api/v1/notifications/settings")
  @PreAuthorize("hasRole('MEMBER')")
  @Operation(summary = "Replace the member's push switches and quiet hours",
      description = "Send every field. A switched-off category blocks its push only; the notification still reaches"
          + " the inbox. Membership and account pushes cannot be switched off. Quiet hours are Damascus time, start"
          + " inclusive and end exclusive, may pass midnight and last at most 16 hours; pushes wait until they end,"
          + " except a request to cancel a purchase. A change reaches waiting pushes within 15 minutes. A kind"
          + " muted through /notifications/preferences stays blocked whatever is set here. 400 INVALID_REQUEST for"
          + " a missing field or a time that is not HH:mm; INVALID_QUIET_HOURS when start equals end or the window"
          + " is longer than 16 hours.")
  public PushSettingsBody savePushSettings(JwtAuthenticationToken a, @Valid @RequestBody PushSettingsBody body) {
    return pushSettings.save(id(a), sid(a), body);
  }

  @PostMapping("/api/v1/notifications/{notificationId}/read")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(RECEIVER)
  public void read(JwtAuthenticationToken a, @PathVariable UUID notificationId) {
    notifications.markRead(id(a), sid(a), role(a), notificationId);
  }

  @PostMapping("/api/v1/notifications/{notificationId}/events")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(RECEIVER)
  @Operation(summary = "Report that the recipient opened or tapped a notification",
      description = "Recorded once per notification and type: a repeat changes nothing. Does not mark it read.")
  public void event(
      JwtAuthenticationToken a, @PathVariable UUID notificationId, @Valid @RequestBody EventRequest body) {
    notifications.recordEvent(id(a), sid(a), role(a), notificationId, body);
  }

  @PostMapping("/api/v1/notifications/read-all")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @PreAuthorize(RECEIVER)
  public void readAll(JwtAuthenticationToken a) {
    notifications.markAllRead(id(a), sid(a), role(a));
  }

  @GetMapping("/api/v1/notifications/preferences")
  @PreAuthorize(RECEIVER)
  public List<PreferenceView> preferences(JwtAuthenticationToken a) {
    return notifications.preferences(id(a), sid(a), role(a));
  }

  @PutMapping("/api/v1/notifications/preferences")
  @PreAuthorize(RECEIVER)
  public List<PreferenceView> mute(JwtAuthenticationToken a, @Valid @RequestBody PreferenceChange body) {
    return notifications.mute(id(a), sid(a), role(a), body);
  }

  @PostMapping("/api/v1/admin/messages")
  @ResponseStatus(HttpStatus.CREATED)
  @PreAuthorize("hasRole('SUPER_ADMIN') or hasAuthority('notification.manage')")
  public MessageResult sendMessage(JwtAuthenticationToken a, @Valid @RequestBody AudienceMessageRequest body) {
    return messages.send(id(a), sid(a), body);
  }

  @GetMapping("/api/v1/admin/messages")
  @PreAuthorize("hasRole('SUPER_ADMIN') or hasAuthority('notification.manage')")
  public List<SentMessageView> messageHistory(JwtAuthenticationToken a) {
    return messages.history(id(a), sid(a));
  }

  @GetMapping("/api/v1/admin/messages/audience")
  @PreAuthorize("hasRole('SUPER_ADMIN') or hasAuthority('notification.manage')")
  public AudienceSize audienceSize(JwtAuthenticationToken a, @RequestParam com.jovx.api.notifications.model.NotificationModels.MessageAudience audience) {
    return messages.audienceSize(id(a), sid(a), audience);
  }

  @GetMapping("/api/v1/admin/notification-stats")
  @PreAuthorize("hasRole('SUPER_ADMIN') or hasAuthority('notification.manage')")
  public DeliveryStats stats(JwtAuthenticationToken a) {
    return messages.stats(id(a), sid(a));
  }

  @GetMapping("/api/v1/admin/notification-settings")
  @PreAuthorize("hasRole('SUPER_ADMIN')")
  public List<SettingView> settings(JwtAuthenticationToken a) {
    return notifications.settings(id(a), sid(a));
  }

  @PutMapping("/api/v1/admin/notification-settings")
  @PreAuthorize("hasRole('SUPER_ADMIN')")
  public List<SettingView> updateSettings(JwtAuthenticationToken a, @Valid @RequestBody NotificationSettingsRequest body) {
    return notifications.updateSettings(id(a), sid(a), body.changes());
  }

  @PostMapping("/api/v1/admin/partner-messages")
  @ResponseStatus(HttpStatus.CREATED)
  @PreAuthorize("hasRole('SUPER_ADMIN') or hasAuthority('notification.manage')")
  public MessageResult message(JwtAuthenticationToken a, @Valid @RequestBody MessageRequest body) {
    return messages.send(id(a), sid(a), body);
  }

  private static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  private static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }

  private static String role(JwtAuthenticationToken a) {
    return a.getToken().getClaimAsString("role");
  }
}
