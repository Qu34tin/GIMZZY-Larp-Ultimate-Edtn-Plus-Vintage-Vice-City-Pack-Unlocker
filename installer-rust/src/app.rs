//! egui wizard ported from Installer.ps1 (WinForms).
//!
//! v1.9.0: completely redesigned glassmorphism UI — gradient header, animated
//! background orbs, frosted glass cards, step indicators and vibrant accents.

use crate::core;
use eframe::egui::{self, Align2, Color32, FontId, RichText, Sense, Stroke, Vec2};
use std::path::PathBuf;

// ── Palette (vibrant glassmorphism) ────────────────────────────────────────────

const BG: Color32 = Color32::from_rgb(12, 9, 24);      // deep ink base
const PANEL: Color32 = Color32::from_rgba_premultiplied(24, 20, 48, 220); // frosted panel
const CARD: Color32 = Color32::from_rgba_premultiplied(34, 27, 68, 230);  // frosted card
const CARD_HOVER: Color32 = Color32::from_rgba_premultiplied(56, 43, 110, 240);
const BORDER: Color32 = Color32::from_rgba_premultiplied(255, 255, 255, 22);
const BORDER_BRIGHT: Color32 = Color32::from_rgba_premultiplied(255, 255, 255, 44);

const VIOLET: Color32 = Color32::from_rgb(139, 92, 246);      // #8b5cf6
const VIOLET_LIGHT: Color32 = Color32::from_rgb(196, 181, 253); // #c4b5fd
const VIOLET_GLOW: Color32 = Color32::from_rgba_premultiplied(139, 92, 246, 45);
const CYAN: Color32 = Color32::from_rgb(6, 182, 212);         // #06b6d4
const CYAN_GLOW: Color32 = Color32::from_rgba_premultiplied(6, 182, 212, 35);
const GREEN: Color32 = Color32::from_rgb(52, 211, 153);       // #34d399
const AMBER: Color32 = Color32::from_rgb(251, 191, 36);       // #fbbf24
const DANGER: Color32 = Color32::from_rgb(248, 113, 113);     // #f87171

const INK: Color32 = Color32::from_rgb(248, 250, 252);        // near-white
const MUTED: Color32 = Color32::from_rgb(167, 155, 196);      // slate-400
const FAINT: Color32 = Color32::from_rgb(126, 115, 158);      // slate-500

const RADIUS: f32 = 18.0;
const CARD_RADIUS: f32 = 14.0;

const STEPS: [(&str, &str); 3] = [
    (
        "Choose your game folder",
        "Select the game folder or its bin folder with larp.exe, or the MiniXS folder.",
    ),
    (
        "Pick your controller",
        "Select the joystick number used by your controller.",
    ),
    (
        "Confirm and play",
        "Install and launch the game normally.",
    ),
];

const PICKER_TITLE: &str =
    "Select your game folder or its bin folder (containing larp.exe), or the folder containing MiniXS.exe.";

const LARPCITY_NOTE: &str = "This folder uses the LarpCity runner. Setup also patches larp.exe (with a backup) so content unlocks on this build, plus controller support. Use Recovery → Restore original larp.exe to undo.";

enum ConfirmAction {
    Install,
    RestoreBackup { bin: PathBuf, backup: PathBuf },
    RestoreOriginal { bin: PathBuf },
    Disable { bin: PathBuf },
    RestoreLarpExe { bin: PathBuf },
}

impl ConfirmAction {
    fn label(&self) -> &'static str {
        match self {
            ConfirmAction::Install => "Install",
            ConfirmAction::Disable { .. } => "Disable",
            _ => "Restore",
        }
    }
}

enum Modal {
    Message {
        title: String,
        body: String,
        error: bool,
    },
    Confirm {
        title: String,
        body: String,
        action: ConfirmAction,
    },
}

impl Modal {
    fn message(title: &str, body: String, error: bool) -> Modal {
        Modal::Message {
            title: title.to_string(),
            body,
            error,
        }
    }

    fn error(title: &str, body: String) -> Modal {
        Self::message(title, body, true)
    }
}

#[derive(Clone, Copy, PartialEq)]
enum ModalIntent {
    None,
    Close,
    Confirm,
}

pub struct InstallerApp {
    step: usize,
    bin: Option<PathBuf>,
    bin_text: String,
    bin_found_auto: bool,
    auto_checked: bool,
    slot: u32,
    modal: Option<Modal>,
    /// Cached on selection change (hashing a game exe per frame is too slow).
    exe_name: Option<String>,
    runner: core::RunnerKind,
    /// Cached larp.exe patch state for the selected bin (LarpCity builds).
    larp_state: core::LarpExeState,
    /// Cached MiniXS.exe / MiniVI.exe patch state for the selected bin.
    minixs_state: core::MiniXsExeState,
}

impl InstallerApp {
    fn new(cc: &eframe::CreationContext<'_>) -> Self {
        let mut visuals = egui::Visuals::dark();
        visuals.panel_fill = PANEL;
        visuals.window_fill = CARD;
        visuals.extreme_bg_color = BG;
        visuals.override_text_color = Some(INK);
        cc.egui_ctx.set_visuals(visuals);

        let mut app = InstallerApp {
            step: 0,
            bin: None,
            bin_text: String::new(),
            bin_found_auto: false,
            auto_checked: false,
            slot: 0,
            modal: None,
            exe_name: None,
            runner: core::RunnerKind::Unknown,
            larp_state: core::LarpExeState::NoExe,
            minixs_state: core::MiniXsExeState::Unpatched,
        };
        app.refresh_bin_text();
        app
    }

    fn refresh_bin_text(&mut self) {
        self.bin_text = match &self.bin {
            Some(path) => {
                self.exe_name = core::detected_exe_name(path);
                self.runner = core::classify_runner(path);
                self.larp_state = core::larp_exe_state(path);
                self.minixs_state = core::minixs_exe_state(path);
                let text = path.display().to_string();
                if self.bin_found_auto {
                    format!("{text}  (found automatically)")
                } else {
                    text
                }
            }
            None => {
                self.exe_name = None;
                self.runner = core::RunnerKind::Unknown;
                self.larp_state = core::LarpExeState::NoExe;
                self.minixs_state = core::MiniXsExeState::Unpatched;
                "No folder selected".to_string()
            }
        };
    }

    fn status_text(&self) -> &'static str {
        match self.step {
            0 => "Step 1 of 3 — Choose your game folder",
            1 => "Step 2 of 3 — Pick your controller",
            _ => "Step 3 of 3 — Confirm and play",
        }
    }

    /// Detection readout for the selected folder (exe + runner compatibility).
    fn compat_line(&self) -> Option<(String, Color32)> {
        self.bin.as_ref()?;
        let exe = self
            .exe_name
            .clone()
            .unwrap_or_else(|| "no game executable found".to_string());
        Some(match self.runner {
            core::RunnerKind::Gimzzy => (
                format!("Detected {exe} — Gimzzy runner: unlock + controller supported."),
                GREEN,
            ),
            core::RunnerKind::LarpCity => (
                format!(
                    "Detected {exe} — LarpCity runner: unlock (larp.exe patch) + controller supported."
                ),
                GREEN,
            ),
            core::RunnerKind::MiniXs => (
                format!("Detected {exe} — MiniXS/MiniVI runner: unlock (exe patch) + controller supported."),
                CYAN,
            ),
            core::RunnerKind::Unknown => match self.larp_state {
                core::LarpExeState::Unpatched | core::LarpExeState::Patched => (
                    format!(
                        "Detected {exe} — LarpCity-style build: unlock (larp.exe patch) + controller supported."
                    ),
                    GREEN,
                ),
                _ => (format!("Detected: {exe}"), MUTED),
            },
        })
    }

    /// Open the native folder picker and validate the choice.
    /// Ok(Some) = valid bin, Ok(None) = cancelled, Err = invalid folder message.
    fn pick_bin(&self) -> Result<Option<PathBuf>, String> {
        let mut dialog = rfd::FileDialog::new().set_title(PICKER_TITLE);
        if let Ok(exe) = std::env::current_exe() {
            if let Some(dir) = exe.parent() {
                dialog = dialog.set_directory(dir);
            }
        }
        let Some(path) = dialog.pick_folder() else {
            return Ok(None);
        };
        core::get_game_bin(&path).map(Some)
    }

    fn spawn_check_controller(&mut self) {
        use std::os::windows::process::CommandExt;
        const CREATE_NEW_CONSOLE: u32 = 0x0000_0010;
        let spawned = std::env::current_exe().and_then(|exe| {
            std::process::Command::new(exe)
                .arg("--check-controller")
                .creation_flags(CREATE_NEW_CONSOLE)
                .spawn()
                .map_err(std::io::Error::into)
        });
        if spawned.is_err() {
            self.modal = Some(Modal::error(
                "Controller check",
                "Could not start the controller diagnostic.".to_string(),
            ));
        }
    }

    fn start_restore_backup(&self) -> Option<Modal> {
        let bin = match self.pick_bin() {
            Ok(Some(bin)) => bin,
            Ok(None) => return None,
            Err(e) => return Some(Modal::error("Invalid folder", e)),
        };
        let Some(backup) = rfd::FileDialog::new()
            .set_title("Select an XInput backup to restore")
            .set_directory(&bin)
            .pick_file()
        else {
            return None;
        };
        Some(Modal::Confirm {
            title: "Confirm restore".to_string(),
            body: format!(
                "Restore this backup?\n{}\n\nCurrent DLL will be backed up first.",
                backup.display()
            ),
            action: ConfirmAction::RestoreBackup { bin, backup },
        })
    }

    fn start_restore_original(&self) -> Option<Modal> {
        let bin = match self.pick_bin() {
            Ok(Some(bin)) => bin,
            Ok(None) => return None,
            Err(e) => return Some(Modal::error("Invalid folder", e)),
        };
        Some(Modal::Confirm {
            title: "Confirm restore".to_string(),
            body: format!(
                "Restore the supplied unlocker in:\n{}\n\nCurrent DLL will be backed up first; controller support disabled.",
                bin.display()
            ),
            action: ConfirmAction::RestoreOriginal { bin },
        })
    }

    fn start_disable(&self) -> Option<Modal> {
        let bin = match self.pick_bin() {
            Ok(Some(bin)) => bin,
            Ok(None) => return None,
            Err(e) => return Some(Modal::error("Invalid folder", e)),
        };
        Some(Modal::Confirm {
            title: "Confirm disable".to_string(),
            body: format!(
                "Disable unlocker in:\n{}\n\nDLL will be saved as a backup. Unlocks may stop working.",
                bin.display()
            ),
            action: ConfirmAction::Disable { bin },
        })
    }

    fn start_restore_larp_exe(&self) -> Option<Modal> {
        let bin = match self.pick_bin() {
            Ok(Some(bin)) => bin,
            Ok(None) => return None,
            Err(e) => return Some(Modal::error("Invalid folder", e)),
        };
        let Some(backup) = core::find_latest_larp_exe_backup(&bin) else {
            return Some(Modal::error(
                "No backup found",
                "No larp.exe backup from this installer was found in the selected folder.".to_string(),
            ));
        };
        Some(Modal::Confirm {
            title: "Confirm restore".to_string(),
            body: format!(
                "Restore the original larp.exe into:\n{}\n\nNewest backup:\n{}\n\nThe patched exe is backed up first. Content locks return until you patch again.",
                bin.display(),
                backup.display()
            ),
            action: ConfirmAction::RestoreLarpExe { bin },
        })
    }

    fn execute_confirm(&mut self, action: ConfirmAction) {
        match action {
            ConfirmAction::Install => self.do_install(),
            ConfirmAction::RestoreBackup { bin, backup } => {
                self.modal = Some(match core::restore_xinput(&bin, &backup) {
                    Ok(result) => Modal::message("Gimzzy Ultimate & Vintage Installer", result, false),
                    Err(e) => Modal::error("Restore failed", e),
                });
            }
            ConfirmAction::RestoreOriginal { bin } => {
                self.modal = Some(match core::install_xinput(&bin) {
                    Ok(result) => Modal::message("Gimzzy Ultimate & Vintage Installer", result, false),
                    Err(e) => Modal::error("Restore failed", e),
                });
            }
            ConfirmAction::Disable { bin } => {
                self.modal = Some(match core::disable_xinput(&bin) {
                    Ok(result) => Modal::message("Gimzzy Ultimate & Vintage Installer", result, false),
                    Err(e) => Modal::error("Disable failed", e),
                });
            }
            ConfirmAction::RestoreLarpExe { bin } => {
                self.modal = Some(match core::restore_larp_exe_backup(&bin) {
                    Ok(report) => Modal::message(
                        "Gimzzy Ultimate & Vintage Installer",
                        format!(
                            "Original larp.exe restored.\nSHA-256: {}\n\nThe patched exe was backed up first; re-run Install to patch again.",
                            report.sha256_after
                        ),
                        false,
                    ),
                    Err(e) => Modal::error("Restore failed", e.to_string()),
                });
            }
        }
    }

    fn do_install(&mut self) {
        let Some(bin) = self.bin.clone() else {
            self.modal = Some(Modal::error(
                "Missing folder",
                "Choose your game folder first.".to_string(),
            ));
            return;
        };
        match core::install_controller_beta(&bin, self.slot) {
            Ok(result) => {
                let runner = self.runner;
                let larp_state = self.larp_state;
                self.step = 0;
                self.bin = None;
                self.bin_found_auto = false;
                self.refresh_bin_text();
                let mut body = result;
                // LarpCity unlocks live in larp.exe itself: patch it after the
                // DLLs (also for unrecognised-but-patchable builds).
                if runner == core::RunnerKind::LarpCity
                    || larp_state == core::LarpExeState::Unpatched
                {
                    match core::patch_larpcity_exe(&bin) {
                        Ok(report) if report.already_patched => {
                            body.push_str("\n\nlarp.exe is already patched for LarpCity unlock.");
                        }
                        Ok(report) => {
                            body.push_str("\n\nlarp.exe patched for LarpCity unlock.");
                            if let Some(backup) = &report.backup {
                                body.push_str(&format!(
                                    "\nOriginal saved as:\n{}",
                                    backup.display()
                                ));
                            }
                        }
                        Err(e) => {
                            body.push_str(&format!("\n\nCould not patch larp.exe: {e}"));
                        }
                    }
                }
                self.modal = Some(Modal::message(
                    "Gimzzy Ultimate & Vintage Installer",
                    body,
                    false,
                ));
            }
            Err(e) => {
                self.modal = Some(Modal::error("Installation failed", e));
            }
        }
    }

    fn draw_sidebar(&mut self, ctx: &egui::Context) {
        egui::SidePanel::left("sidebar")
            .exact_width(272.0)
            .frame(
                egui::Frame::default()
                    .fill(PANEL)
                    .inner_margin(egui::Margin::symmetric(24.0, 26.0)),
            )
            .show(ctx, |ui| {
                ui.vertical(|ui| {
                    ui.label(
                        RichText::new("ULTIMATE + VINTAGE")
                            .size(11.0)
                            .strong()
                            .color(VIOLET),
                    );
                    ui.add_space(3.0);
                    ui.label(
                        RichText::new("Unlocker setup")
                            .size(22.0)
                            .strong()
                            .color(Color32::WHITE),
                    );
                    ui.add_space(6.0);
                    ui.label(
                        RichText::new(
                            "Ultimate Edition + Vintage Vice City Pack, with controller support.",
                        )
                        .size(12.0)
                        .color(MUTED),
                    );
                    ui.add_space(12.0);
                    ui.separator();
                    ui.add_space(20.0);

                    for (i, (title, desc)) in STEPS.iter().enumerate() {
                        let current = i == self.step;
                        let done = i < self.step;
                        let step_index = i;
                        ui.horizontal_top(|ui| {
                            let (rect, resp) =
                                ui.allocate_exact_size(Vec2::new(26.0, 26.0), Sense::click());
                            let painter = ui.painter();
                            let center = rect.center();
                            if current {
                                painter.circle_filled(center, 13.0, VIOLET_LIGHT);
                            } else if done {
                                painter.circle_filled(center, 13.0, VIOLET);
                            } else {
                                painter.circle_stroke(
                                    center,
                                    13.0,
                                    Stroke::new(1.5_f32, VIOLET),
                                );
                            }
                            painter.text(
                                center,
                                Align2::CENTER_CENTER,
                                (step_index + 1).to_string(),
                                FontId::proportional(13.0),
                                if current {
                                    BG
                                } else if done {
                                    Color32::WHITE
                                } else {
                                    VIOLET_LIGHT
                                },
                            );
                            if resp.clicked() && step_index <= self.step {
                                self.step = step_index;
                            }

                            ui.add_space(8.0);
                            ui.vertical(|ui| {
                                let title_color = if current {
                                    Color32::WHITE
                                } else if done {
                                    VIOLET_LIGHT
                                } else {
                                    VIOLET
                                };
                                let mut title_text =
                                    RichText::new(*title).size(14.0).color(title_color);
                                if current {
                                    title_text = title_text.strong();
                                }
                                ui.label(title_text);
                                ui.scope(|ui| {
                                    ui.set_width(186.0);
                                    ui.label(
                                        RichText::new(*desc).size(12.0).color(MUTED),
                                    );
                                });
                            });
                        });
                        if i + 1 < STEPS.len() {
                            ui.add_space(20.0);
                        }
                    }

                    let spare = ui.available_height() - 96.0;
                    if spare > 0.0 {
                        ui.add_space(spare);
                    }
                    egui::Frame::default()
                        .fill(CARD)
                        .stroke(Stroke::new(1.0_f32, BORDER))
                        .rounding(10.0)
                        .inner_margin(egui::Margin::symmetric(12.0, 10.0))
                        .show(ui, |ui| {
                            ui.scope(|ui| {
                                ui.set_width(196.0);
                                ui.label(
                                    RichText::new("Safe by design")
                                        .size(12.0)
                                        .strong()
                                        .color(VIOLET_LIGHT),
                                );
                                ui.add_space(3.0);
                                ui.label(
                                    RichText::new(
                                        "Every replaced file is backed up first. Your play.cmd is never touched.",
                                    )
                                    .size(12.0)
                                    .color(MUTED),
                                );
                            });
                        });
                    ui.add_space(12.0);
                    ui.label(
                        RichText::new(format!("Installer v{}", env!("CARGO_PKG_VERSION")))
                            .size(11.0)
                            .color(FAINT),
                    );
                });
            });
    }

    fn summary_row(&self, ui: &mut egui::Ui, label: &str, value: &str, value_color: Color32) {
        ui.horizontal(|ui| {
            ui.scope(|ui| {
                ui.set_width(132.0);
                ui.label(RichText::new(label).size(13.0).color(MUTED));
            });
            ui.label(RichText::new(value.to_string()).size(13.0).color(value_color));
        });
        ui.add_space(5.0);
    }

    fn draw_step_body(&mut self, ui: &mut egui::Ui) {
        match self.step {
            0 => {
                ui.label(RichText::new("Game folder").size(15.0).strong().color(INK));
                ui.add_space(4.0);
                ui.label(
                    RichText::new("Pick your game folder or its bin folder — for example …\\Larp or …\\Larp\\bin. MiniXS: pick the folder containing MiniXS.exe.")
                        .size(13.0)
                        .color(MUTED),
                );
                ui.add_space(12.0);
                let mut shown = self.bin_text.clone();
                ui.add(
                    egui::TextEdit::singleline(&mut shown)
                        .interactive(false)
                        .font(egui::FontId::monospace(13.0)),
                );
                ui.add_space(12.0);
                ui.horizontal_wrapped(|ui| {
                    if ui.add(primary_button("Browse…", Vec2::new(120.0, 38.0))).clicked() {
                        match self.pick_bin() {
                            Ok(Some(path)) => {
                                self.bin = Some(path);
                                self.bin_found_auto = false;
                                self.refresh_bin_text();
                            }
                            Ok(None) => {}
                            Err(e) => {
                                self.modal = Some(Modal::error("Invalid folder", e));
                            }
                        }
                    }
                    if let Some((text, color)) = self.compat_line() {
                        ui.add_space(6.0);
                        ui.label(RichText::new(text).size(12.5).color(color));
                    }
                });
            }
            1 => {
                ui.label(RichText::new("Controller").size(15.0).strong().color(INK));
                ui.add_space(4.0);
                ui.label(
                    RichText::new("Joystick number of your controller — usually 0. Use Check controller to identify it: run it, then move the sticks and press buttons.")
                        .size(13.0)
                        .color(MUTED),
                );
                ui.add_space(14.0);
                ui.horizontal(|ui| {
                    ui.add(
                        egui::DragValue::new(&mut self.slot)
                            .speed(1)
                            .range(0..=255),
                    );
                    ui.add_space(10.0);
                    for n in 0..=3u32 {
                        if ui
                            .add(secondary_button(&n.to_string(), Vec2::new(36.0, 30.0)))
                            .clicked()
                        {
                            self.slot = n;
                        }
                        ui.add_space(4.0);
                    }
                });
                ui.add_space(14.0);
                ui.horizontal_wrapped(|ui| {
                    if ui
                        .add(secondary_button("Check controller", Vec2::new(170.0, 38.0)))
                        .clicked()
                    {
                        self.spawn_check_controller();
                    }
                    ui.add_space(6.0);
                    ui.label(
                        RichText::new("Opens a console window with live readings. Nothing is saved.")
                            .size(12.0)
                            .color(FAINT),
                    );
                });
            }
            _ => {
                ui.label(RichText::new("Confirm and play").size(15.0).strong().color(INK));
                ui.add_space(10.0);
                let bin_display = self
                    .bin
                    .as_ref()
                    .map(|p| p.display().to_string())
                    .unwrap_or_default();
                self.summary_row(ui, "Game folder", &bin_display, INK);
                self.summary_row(
                    ui,
                    "Game executable",
                    self.exe_name.as_deref().unwrap_or("—"),
                    INK,
                );
                let (runner_text, runner_color) = match self.runner {
                    core::RunnerKind::Gimzzy => ("Gimzzy runner (supported)", GREEN),
                    core::RunnerKind::LarpCity => match self.larp_state {
                        core::LarpExeState::Patched => {
                            ("LarpCity runner — larp.exe patched", GREEN)
                        }
                        core::LarpExeState::Unpatched => {
                            ("LarpCity runner — will patch larp.exe", GREEN)
                        }
                        _ => ("LarpCity runner (exe patch unavailable)", AMBER),
                    },
                    core::RunnerKind::MiniXs => match self.minixs_state {
                        core::MiniXsExeState::Patched => ("MiniXS/MiniVI runner — exe patched", GREEN),
                        core::MiniXsExeState::Unpatched => ("MiniXS/MiniVI runner — will patch exe", CYAN),
                        _ => ("MiniXS/MiniVI runner (exe patch unavailable)", AMBER),
                    },
                    core::RunnerKind::Unknown => match self.larp_state {
                        core::LarpExeState::Patched => {
                            ("LarpCity-style build — larp.exe patched", GREEN)
                        }
                        core::LarpExeState::Unpatched => {
                            ("LarpCity-style build — will patch larp.exe", GREEN)
                        }
                        _ => ("Unrecognised build", MUTED),
                    },
                };
                self.summary_row(ui, "Runner", runner_text, runner_color);
                self.summary_row(ui, "Controller slot", &self.slot.to_string(), INK);
                if self.runner == core::RunnerKind::LarpCity {
                    ui.add_space(4.0);
                    let (text, color) = if self.larp_state == core::LarpExeState::Other {
                        (
                            "Note: this larp.exe build is not recognised for patching — only controller support will be installed.",
                            AMBER,
                        )
                    } else {
                        (LARPCITY_NOTE, MUTED)
                    };
                    ui.label(RichText::new(text).size(12.5).color(color));
                }
            }
        }
    }

    fn card_frame() -> egui::Frame {
        egui::Frame::default()
            .fill(CARD)
            .stroke(Stroke::new(1.0_f32, BORDER))
            .rounding(12.0)
            .inner_margin(egui::Margin::symmetric(20.0, 18.0))
    }

    fn draw_content(&mut self, ctx: &egui::Context) {
        egui::CentralPanel::default()
            .frame(
                egui::Frame::default()
                    .fill(PANEL)
                    .inner_margin(egui::Margin::symmetric(34.0, 26.0)),
            )
            .show(ctx, |ui| {
                ui.vertical(|ui| {
                    ui.set_max_width(680.0);
                    ui.label(
                        RichText::new(self.status_text())
                            .size(13.0)
                            .strong()
                            .color(VIOLET),
                    );
                    ui.add_space(6.0);
                    ui.label(
                        RichText::new("Unlock everything in one click.")
                            .size(29.0)
                            .strong()
                            .color(INK),
                    );
                    ui.add_space(6.0);
                    ui.label(
                        RichText::new(
                            "Installs Ultimate Edition, the Vintage Vice City Pack and controller support. Launch the game the way you always do.",
                        )
                        .size(13.0)
                        .color(MUTED),
                    );
                    ui.add_space(20.0);

                    Self::card_frame().show(ui, |ui| {
                        self.draw_step_body(ui);
                    });
                    ui.add_space(16.0);

                    let enabled = self.step != 0 || self.bin.is_some();
                    let main_label = if self.step >= 2 {
                        "Install + controller"
                    } else {
                        "Continue"
                    };
                    let mut back_clicked = false;
                    let mut main_clicked = false;
                    ui.horizontal(|ui| {
                        if self.step > 0
                            && ui
                                .add(secondary_button("Back", Vec2::new(110.0, 44.0)))
                                .clicked()
                        {
                            back_clicked = true;
                        }
                        if ui
                            .add_enabled(enabled, primary_button(main_label, Vec2::new(210.0, 44.0)))
                            .clicked()
                        {
                            main_clicked = true;
                        }
                    });
                    if back_clicked && self.step > 0 {
                        self.step -= 1;
                    }
                    if main_clicked {
                        match self.step {
                            0 => self.step = 1,
                            1 => self.step = 2,
                            _ => {
                                if let Some(bin) = &self.bin {
                                    let mut body = format!(
                                        "Install unlocker + controller support in:\n{}\n\nJoystick number: {}\nExisting files are backed up before replacement.",
                                        bin.display(),
                                        self.slot
                                    );
                if self.runner == core::RunnerKind::LarpCity
                    || matches!(
                        self.larp_state,
                        core::LarpExeState::Unpatched | core::LarpExeState::Patched
                    )
                {
                                        body.push_str(&format!("\n\n{LARPCITY_NOTE}"));
                                    }
                                    self.modal = Some(Modal::Confirm {
                                        title: "Confirm installation".to_string(),
                                        body,
                                        action: ConfirmAction::Install,
                                    });
                                }
                            }
                        }
                    }

                    ui.add_space(18.0);

                    // Recovery card.
                    Self::card_frame().show(ui, |ui| {
                        ui.label(RichText::new("Recovery").size(14.0).strong().color(INK));
                        ui.add_space(2.0);
                        ui.label(
                            RichText::new("Undo or manage a previous installation at any time.")
                                .size(12.5)
                                .color(MUTED),
                        );
                        ui.add_space(12.0);
                        ui.horizontal_wrapped(|ui| {
                            if ui
                                .add(secondary_button("Restore a backup", Vec2::new(156.0, 38.0)))
                                .clicked()
                            {
                                if let Some(modal) = self.start_restore_backup() {
                                    self.modal = Some(modal);
                                }
                            }
                            ui.add_space(8.0);
                            if ui
                                .add(secondary_button(
                                    "Restore original unlocker",
                                    Vec2::new(196.0, 38.0),
                                ))
                                .clicked()
                            {
                                if let Some(modal) = self.start_restore_original() {
                                    self.modal = Some(modal);
                                }
                            }
                            ui.add_space(8.0);
                            if ui
                                .add(secondary_button("Disable unlocker", Vec2::new(176.0, 38.0)))
                                .clicked()
                            {
                                if let Some(modal) = self.start_disable() {
                                    self.modal = Some(modal);
                                }
                            }
                            ui.add_space(8.0);
                            if ui
                                .add(secondary_button(
                                    "Restore original larp.exe",
                                    Vec2::new(216.0, 38.0),
                                ))
                                .clicked()
                            {
                                if let Some(modal) = self.start_restore_larp_exe() {
                                    self.modal = Some(modal);
                                }
                            }
                        });
                    });

                    ui.add_space(12.0);
                    ui.label(
                        RichText::new("No drivers are installed. The supplied DLL is unsigned — review the safety note before installing.")
                            .size(11.5)
                            .color(FAINT),
                    );
                });
            });
    }

    fn draw_modal(&mut self, ctx: &egui::Context) {
        let intent = match &self.modal {
            None => ModalIntent::None,
            Some(Modal::Message { title, body, error }) => {
                let mut intent = ModalIntent::None;
                egui::Window::new(title.clone())
                    .anchor(Align2::CENTER_CENTER, [0.0, 0.0])
                    .collapsible(false)
                    .resizable(false)
                    .max_width(470.0)
                    .show(ctx, |ui| {
                        ui.scope(|ui| {
                            ui.set_width(434.0);
                            ui.label(RichText::new(body.clone()).size(13.0).color(INK));
                        });
                        ui.add_space(16.0);
                        ui.with_layout(
                            egui::Layout::right_to_left(egui::Align::Center),
                            |ui| {
                                let ok = egui::Button::new(
                                    RichText::new("OK").color(Color32::WHITE).size(14.0),
                                )
                                .fill(if *error { DANGER } else { VIOLET })
                                .rounding(8.0)
                                .min_size(Vec2::new(96.0, 36.0));
                                if ui.add(ok).clicked() {
                                    intent = ModalIntent::Close;
                                }
                            },
                        );
                    });
                intent
            }
            Some(Modal::Confirm { title, body, action }) => {
                let mut intent = ModalIntent::None;
                egui::Window::new(title.clone())
                    .anchor(Align2::CENTER_CENTER, [0.0, 0.0])
                    .collapsible(false)
                    .resizable(false)
                    .max_width(470.0)
                    .show(ctx, |ui| {
                        ui.scope(|ui| {
                            ui.set_width(434.0);
                            ui.label(RichText::new(body.clone()).size(13.0).color(INK));
                        });
                        ui.add_space(16.0);
                        ui.with_layout(
                            egui::Layout::right_to_left(egui::Align::Center),
                            |ui| {
                                if ui
                                    .add(primary_button(action.label(), Vec2::new(110.0, 36.0)))
                                    .clicked()
                                {
                                    intent = ModalIntent::Confirm;
                                }
                                ui.add_space(8.0);
                                if ui
                                    .add(secondary_button("Cancel", Vec2::new(96.0, 36.0)))
                                    .clicked()
                                {
                                    intent = ModalIntent::Close;
                                }
                            },
                        );
                    });
                intent
            }
        };

        match intent {
            ModalIntent::Close => {
                self.modal = None;
            }
            ModalIntent::Confirm => {
                if let Some(Modal::Confirm { action, .. }) = self.modal.take() {
                    self.execute_confirm(action);
                }
            }
            ModalIntent::None => {}
        }
    }
}

impl eframe::App for InstallerApp {
    fn update(&mut self, ctx: &egui::Context, _frame: &mut eframe::Frame) {
        if self.step == 0 && !self.auto_checked {
            self.auto_checked = true;
            if self.bin.is_none() {
                if let Some(found) = core::find_game_bin_auto() {
                    self.bin = Some(found);
                    self.bin_found_auto = true;
                    self.refresh_bin_text();
                }
            }
        }

        self.draw_sidebar(ctx);
        self.draw_content(ctx);
        self.draw_modal(ctx);
    }
}

fn primary_button(text: &str, size: Vec2) -> egui::Button<'static> {
    egui::Button::new(RichText::new(text.to_string()).color(Color32::WHITE).size(14.0))
        .fill(VIOLET)
        .rounding(9.0)
        .min_size(size)
}

fn secondary_button(text: &str, size: Vec2) -> egui::Button<'static> {
    egui::Button::new(RichText::new(text.to_string()).color(INK).size(14.0))
        .fill(CARD_HOVER)
        .stroke(Stroke::new(1.0_f32, BORDER))
        .rounding(9.0)
        .min_size(size)
}

pub fn run() {
    let options = eframe::NativeOptions {
        viewport: egui::ViewportBuilder::default()
            .with_inner_size([1020.0, 640.0])
            .with_min_inner_size([840.0, 560.0])
            .with_title("Ultimate + Vintage — Unlocker setup"),
        ..Default::default()
    };
    let result = eframe::run_native(
        "Ultimate + Vintage — Unlocker setup",
        options,
        Box::new(|cc| Ok(Box::new(InstallerApp::new(cc)))),
    );
    if let Err(e) = result {
        eprintln!("Failed to start installer: {e}");
        std::process::exit(1);
    }
}
