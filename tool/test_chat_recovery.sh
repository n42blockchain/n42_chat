#!/usr/bin/env bash
# Focused offline regression suite. Run flutter pub get first.
set -euo pipefail
cd "$(dirname "$0")/.."
flutter test --no-pub -r expanded \
  test/unit/repositories/{message_repository_impl,message_history_visibility,auth_repository_impl,message_report_repository,matrix_content_report_repository,matrix_content_report_wire}_test.dart \
  test/unit/datasources/{scheduled_message_concurrency,scheduled_message_removal,chat_history_clear_store,scheduled_send_session}_test.dart \
  test/unit/services/{translation_privacy,translation_service,image_translation_coordinator,on_device_translation_service,url_preview_service,room_join_service,mini_app_bridge_service,local_calendar_suggestion}_test.dart \
  test/presentation/widgets/chat/{url_preview_identity,calendar_event_action}_test.dart \
  test/presentation/pages/{mini_app_page,chat_message_report,user_profile_report,moment_report_dialog,group_settings_report}_test.dart \
  test/security/mini_app*test.dart \
  test/unit/helpers/mini_app_launcher_helper_test.dart \
  test/unit/encryption/{session_preserving_client,token_device_session}_test.dart \
  test/unit/blocs/auth_bloc_test.dart \
  test/unit/utils/event_message_data_test.dart \
  test/unit/blocs/chat_bloc_test.dart \
  test/unit/services/{matrix_catch_up_repository,chat_catch_up}_test.dart \
  test/unit/datasources/contact_privacy_test.dart
