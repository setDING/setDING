#!/usr/bin/env bash
# Copies the screenshots used by the README and the website from
# app/build/screenshots (make screenshots) to docs/screenshots.
# With --partial (make screenshots ONLY=…) it copies only the screenshots that
# were rendered and skips the others; without it every one must exist.
# English files are rendered in the dark theme, *_de files in German and the
# light theme. The list below is the single source; docs/screenshots/README.md
# explains it.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT/app/build/screenshots"
DST="$ROOT/docs/screenshots"
partial=0
[ "${1:-}" = --partial ] && partial=1

# <file in docs/screenshots without .png> <rendered name without language and .png>
map=(
  live 7_diagrams
  set 2_set
  sets 1_sets
  song 3_song
  songs 3_songs
  sequence 10_set_sequence
  sequence_codes 10b_sequence_codes
  editor 9_editor
  drums 11_live_drums
  drums_phone 11b_live_drums_phone
  drums_subdivisions 11c_live_drums_subdivisions
  drums_compound 11h_live_drums_compound
  drums_subdivision_rings 11d_live_drums_subdivision_rings
  drums_subdivision_pie 11e_live_drums_subdivision_pie
  drums_subdivision_ball 11f_live_drums_subdivision_ball
  drums_font 11g_live_drums_font
  drums_notes 11i_live_drums_notes
  drums_note_dialog 11j_live_drums_note_dialog
  live_click 25_live_click
  live_capo 25b_live_capo
  live_font_menu 25c_live_font_menu
  live_diagrams_menu 25d_live_diagrams_menu
  live_pdf_cropped 25e_live_pdf_cropped
  live_hidden_parts 25f_live_hidden_parts
  organization 12_organization
  person_name 12a_person_name
  request_organization 12c_request_organization
  request_organization_pending 12d_request_organization_pending
  invite 13_invite
  join_scan 13b_join_scan
  join_scan_tablet 13c_join_scan_tablet
  invite_band_hint 14a_invite_band_hint
  band 14_band
  settings 15_settings
  self_hosted_server 60_self_hosted_server
  settings_musician 16_settings_musician
  settings_voice_hint 16a_settings_voice_hint
  settings_chorus_once 17b_settings_chorus_once
  settings_numeral_spelling 17c_settings_numeral_spelling
  settings_bass 49_settings_bass
  bass_diagrams 50_bass_diagrams
  violin_diagrams 66_violin_diagrams
  violin_full_chords 66b_violin_full_chords
  settings_violin 66c_settings_violin
  chord_tones 67_chord_tones
  settings_general 18_settings_general
  settings_search 17d_settings_search
  settings_language 18b_settings_language
  settings_first_day_of_week 18c_settings_first_day_of_week
  settings_editor 18d_settings_editor
  settings_live 19_settings_live
  settings_verse_chords 19b_settings_verse_chords
  settings_song_display 20_settings_song_display
  song_display_editor 21_song_display_editor
  set_menu 2b_set_menu
  sets_tools 2c_sets_tools
  repertoire 2e_repertoire
  repertoire_versions 2e1_repertoire_versions
  song_history_organization 2e2_song_history_organization
  new_set_import 2d_new_set_import
  set_dialog_time 2d1_set_dialog_time
  song_picker 2e_song_picker
  song_picker_titles 2e1_song_picker_titles
  marker_dialog 2c_marker_dialog
  set_marker_notes 2f_set_marker_notes
  marker_notes 2g_marker_notes
  live_marker 4c_live_marker
  live_marker_notes 4d_live_marker_notes
  live_controls 4b_live_controls
  live_set_scrub 4g_live_set_scrub
  live_continues 4q_live_continues
  live_wake_lock 4h_live_wake_lock
  live_wake_lock_icon 4i_live_wake_lock_icon
  live_clock 4j_live_clock
  live_battery 4k_live_battery
  live_back_again 4l_live_back_again
  live_set_end 4m_live_set_end
  live_resume 4n_live_resume
  live_quick_button 4o_live_quick_button
  settings_live_quick 4p_settings_live_quick
  live_tap_zones 4o_live_tap_zones
  annotations 17_annotations
  annotations_live 17b_annotations_live
  annotations_colors 17c_annotations_colors
  annotations_zoom 17e_annotations_zoom
  note_space 17d_note_space
  settings_midi 22_settings_midi
  live_midi 22b_live_midi
  live_midi_sheet 22c_live_midi_sheet
  midi_program_picker 22d_midi_program_picker
  editor_labels 23_editor_labels
  import_labels 23b_import_labels
  songs_selected 3c_songs_selected
  songs_index 3d_songs_index
  editor_ccli 24_editor_ccli
  editor_songselect 24b_editor_songselect
  editor_ccli_footer 24c_editor_ccli_footer
  editor_headings 24d_editor_headings
  editor_english_labels 24e_editor_english_labels
  editor_grid_rows 24f_editor_grid_rows
  editor_bar_marks 24i_editor_bar_marks
  editor_tag_spelling 24g_editor_tag_spelling
  sync_hint 26_sync_hint
  set_export 27_set_export
  set_import 27b_set_import
  set_import_result 27c_set_import_result
  set_pdf_exported 28_set_pdf_exported
  set_export_pdf 28b_set_export_pdf
  set_list_pdf_page 28c_set_list_pdf_page
  lilypond 29_lilypond
  shortcuts 30_shortcuts
  editor_auto_close 31_editor_auto_close
  editor_chorus_labels 33_editor_chorus_labels
  editor_tags 33b_editor_tags
  editor_directive_words 33f_editor_directive_words
  editor_section_label 33c_editor_section_label
  editor_rename_section 33d_editor_rename_section
  editor_renumber_verses 33e_editor_renumber_verses
  editor_save 32_editor_save
  editor_settings_panel 32m_editor_settings_panel
  editor_command_row 32n_editor_command_row
  editor_transpose 32l_editor_transpose
  editor_start 32k_editor_start
  editor_problem_list 32j_editor_problem_list
  editor_problems 32i_editor_problems
  editor_outline 32h_editor_outline
  editor_copy_chords 32g_editor_copy_chords
  editor_chord_mode 32f_editor_chord_mode
  editor_improvements 24h_editor_improvements
  editor_no_preview 32e_editor_no_preview
  editor_follow 32d_editor_follow
  editor_draft 32c_editor_draft
  offline_status 34_offline_status
  account 35_account
  change_password 35b_change_password
  change_name 35c_change_name
  sign_up 35d_sign_up
  name_format 35e_name_format
  http_server_warning 35f_http_server_warning
  too_many_attempts 35g_too_many_attempts
  foreign_response 35h_foreign_response
  account_switch 35i_account_switch
  accounts 35j_accounts
  remove_account 35k_remove_account
  delete_account 36_delete_account
  song_export 37_song_export
  song_export_pdf 37d_song_export_pdf
  song_export_my_pdfs 37f_song_export_my_pdfs
  song_pdf_page 37e_song_pdf_page
  song_import 37b_song_import
  song_import_skipped 37c_song_import_skipped
  songs_conversions 38_songs_conversions
  song_conversion_banner 38b_song_conversion_banner
  song_details_key 47_song_details_key
  song_details_sequence 47c_song_details_sequence
  song_details_tags 47d_song_details_tags
  song_details_links 47e_song_details_links
  sequence_dialog_suggestion 47d_sequence_dialog_suggestion
  section_two_names 47f_section_two_names
  editor_invalid_key 48_editor_invalid_key
  editor_unknown_chord 48c_editor_unknown_chord
  editor_chord_problem 48e_editor_chord_problem
  editor_key_mismatch 48d_editor_key_mismatch
  editor_preview_key 48b_editor_preview_key
  import_dialog 47a_import_dialog
  import_keys 47b_import_keys
  adjustment_offer 42_adjustment_offer
  live_stacked_choruses 4f_live_stacked_choruses
  song_phone_menu 42c_song_phone_menu
  set_language_version 41_set_language_version
  language_versions 40_language_versions
  language_version_picker 40b_language_version_picker
  version_label_list 40c_version_label_list
  create_version 40d_create_version
  songs_languages 39_songs_languages
  songs_language_filter 39a_songs_language_filter
  song_language 39b_song_language
  songs_band_key 3e_songs_band_key
  songs_tags 42_songs_tags
  tag_manager 42b_tag_manager
  song_view_tags 42e_song_view_tags
  song_list_tags 42f_song_list_tags
  tag_selection 42c_tag_selection
  songs_played 42b_songs_played
  no_band 43_no_band
  band_switcher 43b_band_switcher
  set_copy_to_band 43c_set_copy_to_band
  settings_auto_backup 43_settings_auto_backup
  settings_help 51_settings_help
  start_failed 73_start_failed
  start_failed_newer 75_start_failed_newer
  stuck_changes 74_stuck_changes
  settings_support 64_settings_support
  introduction 65_introduction
  introduction_sets 65b_introduction_sets
  set_phone 2d_set_phone
  live_phone 7b_live_phone
  editor_phone 9d_editor_phone
  settings_app_menu_entry 52_settings_app_menu_entry
  settings_update_google_play 62_settings_update_google_play
  settings_update_install 62b_settings_update_install
  settings_check_update 62c_settings_check_update
  settings_beta_versions 62e_settings_beta_versions
  settings_older_server 62d_settings_older_server
  overview 44_overview
  tuner 60_tuner
  tuner_reference 60b_tuner_reference
  tuner_tunings 60c_tuner_tunings
  tuner_tuning_editor 60d_tuner_tuning_editor
  overview_readiness 44c_overview_readiness
  overview_readiness_battery 44e_overview_readiness_battery
  overview_sync 44f_overview_sync
  page_turner_offer 44d_page_turner_offer
  settings_page_turner 19b_settings_page_turner
  settings_space_beat 19c_settings_space_beat
  settings_beat_subdivision 19d_settings_beat_subdivision
  settings_click_subdivision 19f_settings_click_subdivision
  settings_click_volume 19e_settings_click_volume
  settings_click_sound 19g_settings_click_sound
  songs_trash 45_songs_trash
  songs_trash_menu 45b_songs_trash_menu
  songs_trash_pdf 45c_songs_trash_pdf
  backup_replace_choice 44_backup_replace_choice
  backup_replace 44b_backup_replace
  hide_local_library 45_hide_local_library
  chord_view_chords 46_chord_view_chords
  chord_view_nashville 46_chord_view_nashville
  chord_view_numerals 46_chord_view_numerals
  chord_view_menu 46b_chord_view_menu
  chord_view_numerals_symbol 46c_chord_view_numerals_symbol
  songs_review 53_songs_review
  song_review_banner 53b_song_review_banner
  song_report_sheet 53c_song_report_sheet
  song_report_marking 53d_song_report_marking
  song_reports 53e_song_reports
  song_report_refused 53f_song_report_refused
  song_conflict 54_song_conflict
  song_conflict_phone 54b_song_conflict_phone
  song_reports_menu 53g_song_reports_menu
  set_lineup 54_set_lineup
  lineup_dialog 54b_lineup_dialog
  lineup_notify 54c_lineup_notify
  overview_substitute 54d_overview_substitute
  lineup_contacts 54e_lineup_contacts
  lineup_pick_contact 54f_lineup_pick_contact
  contact_new 54g_contact_new
  contact_invite 54h_contact_invite
  song_attachment_menu 55_song_attachment_menu
  song_attachment_refused 55b_song_attachment_refused
  song_attachment_storage 55c_song_attachment_storage
  song_pdf_crop 55d_song_pdf_crop
  my_pdfs 55e_my_pdfs
  song_sources 56_song_sources
  live_projection_start 63_live_projection_start
  projection_sheet 63b_projection_sheet
  projection_bar 63c_projection_bar
  settings_projection_off 63f_settings_projection_off
  settings_projection 63d_settings_projection
  settings_projection_turns 63e_settings_projection_turns
  chord_grid 57_chord_grid
  chord_hyphen 58_chord_hyphen
  set_share_link 61_set_share_link
  link_not_available 61b_link_not_available
  web_sign_in_link 61c_web_sign_in_link
  scope_panel 68_scope_panel
  scope_set_row 68b_scope_set_row
  other_band_sets 71_other_band_sets
  other_band_set 71b_other_band_set
  other_band_set_copy 71c_other_band_set_copy
  other_band_gig 71d_other_band_gig
  scope_live_key 68c_scope_live_key
  band_arrangement 70_band_arrangement
  band_key_menu 69_band_key_menu
  band_key_confirm 69b_band_key_confirm
  band_key_undo 69c_band_key_undo
  live_temporary_key 70_live_temporary_key
  live_temporary_key_menu 70b_live_temporary_key_menu
  live_sync 70d_live_sync
  live_temporary_order 70c_live_temporary_order
  settings_propresenter 72_settings_propresenter
  propresenter_format 72b_propresenter_format
  propresenter_preview 72c_propresenter_preview
  propresenter_choose 72d_propresenter_choose
  propresenter_done 72e_propresenter_done
  song_changes 73_song_changes
  song_changes_phone 73b_song_changes_phone
)

copied=0
copy() {
  if [ "$partial" = 1 ] && [ ! -e "$SRC/$1.png" ]; then return; fi
  cp "$SRC/$1.png" "$DST/$2.png"
  copied=$((copied + 1))
}
for ((i = 0; i < ${#map[@]}; i += 2)); do
  name="${map[i]}" shot="${map[i + 1]}"
  copy "en_$shot" "$name"
  copy "de_$shot" "${name}_de"
done
if [ "$copied" = 0 ] && ! compgen -G "$SRC/*_store_*.png" >/dev/null; then
  echo "No screenshot of the list was rendered" >&2
  exit 1
fi
echo "Copied $copied screenshots to docs/screenshots"

# The pictures of the welcome pages (ADR-0076) are bundled with the app; they
# follow their screenshots (app/test/introduction_test.dart checks it).
for name in join_scan join_scan_tablet set editor live set_phone editor_phone live_phone; do
  for f in "$name" "${name}_de"; do
    cp "$DST/$f.png" "$ROOT/app/assets/introduction/$f.png"
  done
done

# The store screenshots are composed, not copied (docs/store/README.md).
if compgen -G "$SRC/*_store_*.png" >/dev/null; then
  "$ROOT/tool/store-screenshots.sh"
fi
