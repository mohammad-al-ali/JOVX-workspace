package com.jovx.api.notifications.push;

import static org.junit.jupiter.api.Assertions.assertEquals;

import com.jovx.api.notifications.model.NotificationModels.PushResult;
import org.junit.jupiter.api.Test;

/** What Firebase's answers mean, in the shape the HTTP v1 API sends them. */
class FcmPushSenderTest {
  private static String error(String status, String message, String errorCode) {
    return """
        {"error":{"code":0,"status":"%s","message":"%s","details":[
          {"@type":"type.googleapis.com/google.firebase.fcm.v1.FcmError","errorCode":"%s"}]}}"""
        .formatted(status, message, errorCode);
  }

  @Test
  void aTokenOfAnotherFirebaseProjectIsToldApartFromOtherRefusals() {
    var mismatch = error("PERMISSION_DENIED", "SenderId mismatch", "SENDER_ID_MISMATCH");
    assertEquals("SENDER_ID_MISMATCH", FcmPushSender.errorCode(mismatch));
    assertEquals(PushResult.WRONG_PROJECT, FcmPushSender.resultOf(403, mismatch));

    // The messaging API is switched off in the project: the token is fine.
    var disabled = "{\"error\":{\"code\":403,\"status\":\"PERMISSION_DENIED\",\"message\":\"disabled\"}}";
    assertEquals("PERMISSION_DENIED", FcmPushSender.errorCode(disabled));
    assertEquals(PushResult.FAILED, FcmPushSender.resultOf(403, disabled));
  }

  @Test
  void deadTokensAreForgottenAndPassingFailuresTriedAgain() {
    assertEquals(PushResult.SENT, FcmPushSender.resultOf(200, "{\"name\":\"projects/p/messages/1\"}"));
    assertEquals(PushResult.INVALID_TOKEN,
        FcmPushSender.resultOf(404, error("NOT_FOUND", "Requested entity was not found.", "UNREGISTERED")));
    assertEquals(PushResult.INVALID_TOKEN, FcmPushSender.resultOf(400,
        error("INVALID_ARGUMENT", "The registration token is not a valid FCM registration token", "INVALID_ARGUMENT")));
    for (int status : new int[] {401, 429, 500, 503})
      assertEquals(PushResult.RETRY, FcmPushSender.resultOf(status, "{}"));
  }

  @Test
  void anAnswerThatIsNotFirebasesIsUnknown() {
    assertEquals("UNKNOWN", FcmPushSender.errorCode("<html>proxy</html>"));
    assertEquals("UNKNOWN", FcmPushSender.errorCode(""));
    assertEquals(PushResult.FAILED, FcmPushSender.resultOf(403, "<html>proxy</html>"));
  }
}
