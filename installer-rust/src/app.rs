//! egui wizard ported from Installer.ps1 (WinForms).

use crate::core;
use eframe::egui::{self, Align2, Color32, FontId, RichText, Sense, Stroke, Vec2};
use std::path::PathBuf;

const PURPLE: Color32 = Color32::from_rgb(124, 58, 237); // #7c3aed
const SIDEBAR: Color32 = Color32::from_rgb(46, 16, 101); // #2e1065
const SIDEBAR_LIGHT: Color32 = Color32::from_rgb(167, 139, 250); // #a78bfa
const SIDEBAR_XLIGHT: Color32 = Color32::from_rgb(196, 181, 253); // #c4b5fd
const INK: Color32 = Color32::from_rgb(15, 23, 42); // #0f172a
const MUTED: Color32 = Color32::from_rgb(100, 116, 139); // #64748b
const BG: Color32 = Color32::from_rgb(247, 249, 251); // #f7f9fb
const BORDER: Color32 = Color32::from_rgb(226, 232, 240); // #e2e8f0
const DANGER: Color32 = Color32::from_rgb(185, 28, 28);

const STEPS: [(&str, &str); 3] = [
    (
        "Choose your game folder",
        "Select the bin folder with larp.exe, or the MiniXS folder.",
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

const PICKER_TITLE: &str = "Select your game bin folder containing larp.exe, or the folder containing MiniXS.exe.";

enum ConfirmAction {
    Install,
    RestoreBackup { bin: PathBuf, backup: PathBuf },
    RestoreOriginal { bin: PathBuf },
    Disable { bin: PathBuf },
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
}

impl InstallerApp {
    fn new(cc: &eframe::CreationContext<'_>) -> Self {
        cc.egui_ctx.set_visuals(egui::Visuals::light());
        let mut app = InstallerApp {
            step: 0,
            bin: None,
            bin_text: String::new(),
            bin_found_auto: false,
            auto_checked: false,
            slot: 0,
            modal: None,
        };
        app.refresh_bin_text();
        app
    }

    fn refresh_bin_text(&mut self) {
        self.bin_text = match &self.bin {
            Some(path) => {
                let text = path.display().to_string();
                if self.bin_found_auto {
                    format!("{text}  (found automatically)")
                } else {
                    text
                }
            }
            None => "No folder selected".to_string(),
        };
    }

    fn status_text(&self) -> &'static str {
        match self.step {
            0 => "Step 1 of 3 — Choose your game folder",
            1 => "Step 2 of 3 — Pick your controller",
            _ => "Step 3 of 3 — Confirm and play",
        }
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
                self.step = 0;
                self.bin = None;
                self.bin_found_auto = false;
                self.refresh_bin_text();
                self.modal = Some(Modal::message(
                    "Gimzzy Ultimate & Vintage Installer",
                    result,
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
            .exact_width(300.0)
            .frame(
                egui::Frame::default()
                    .fill(SIDEBAR)
                    .inner_margin(egui::Margin::symmetric(28.0, 28.0)),
            )
            .show(ctx, |ui| {
                ui.vertical(|ui| {
                    ui.label(
                        RichText::new("Ultimate + Vintage")
                            .size(20.0)
                            .strong()
                            .color(Color32::WHITE),
                    );
                    ui.label(
                        RichText::new("Unlocker setup")
                            .size(12.0)
                            .color(SIDEBAR_LIGHT),
                    );
                    ui.add_space(42.0);

                    for (i, (title, desc)) in STEPS.iter().enumerate() {
                        let current = i == self.step;
                        let done = i < self.step;
                        let step_index = i;
                        ui.horizontal_top(|ui| {
                            let (rect, resp) =
                                ui.allocate_exact_size(Vec2::new(26.0, 26.0), Sense::click());
                            let painter = ui.painter();
                            let center = rect.center();
                            if current || done {
                                painter.circle_filled(center, 13.0, PURPLE);
                            } else {
                                painter.circle_stroke(
                                    center,
                                    13.0,
                                    Stroke::new(1.5_f32, SIDEBAR_LIGHT),
                                );
                            }
                            painter.text(
                                center,
                                Align2::CENTER_CENTER,
                                (step_index + 1).to_string(),
                                FontId::proportional(13.0),
                                if current || done {
                                    Color32::WHITE
                                } else {
                                    SIDEBAR_XLIGHT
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
                                    SIDEBAR_XLIGHT
                                } else {
                                    SIDEBAR_LIGHT
                                };
                                let mut title_text =
                                    RichText::new(*title).size(14.0).color(title_color);
                                if current {
                                    title_text = title_text.strong();
                                }
                                ui.label(title_text);
                                ui.scope(|ui| {
                                    ui.set_width(200.0);
                                    ui.label(
                                        RichText::new(*desc).size(12.0).color(SIDEBAR_LIGHT),
                                    );
                                });
                            });
                        });
                        if i + 1 < STEPS.len() {
                            ui.add_space(20.0);
                        }
                    }

                    let spare = ui.available_height() - 64.0;
                    if spare > 0.0 {
                        ui.add_space(spare);
                    }
                    ui.label(
                        RichText::new("Safe by design")
                            .size(12.0)
                            .strong()
                            .color(SIDEBAR_XLIGHT),
                    );
                    ui.add_space(4.0);
                    ui.label(
                        RichText::new(
                            "Every replaced file is backed up first. Your play.cmd is never touched.",
                        )
                        .size(12.0)
                        .color(SIDEBAR_LIGHT),
                    );
                });
            });
    }

    fn draw_step_body(&mut self, ui: &mut egui::Ui) {
        match self.step {
            0 => {
                ui.label(RichText::new("Choose your game folder").size(14.0).strong().color(INK));
                ui.add_space(4.0);
                ui.label(
                    RichText::new("Select your game bin folder containing larp.exe, or the folder containing MiniXS.exe.")
                        .size(13.0)
                        .color(MUTED),
                );
                ui.add_space(14.0);
                ui.horizontal(|ui| {
                    ui.scope(|ui| {
                        ui.set_width(470.0);
                        egui::Frame::default()
                            .fill(Color32::WHITE)
                            .stroke(Stroke::new(1.0_f32, BORDER))
                            .rounding(4.0)
                            .inner_margin(egui::Margin::symmetric(8.0, 7.0))
                            .show(ui, |ui| {
                                ui.label(
                                    RichText::new(self.bin_text.clone())
                                        .size(14.0)
                                        .color(INK),
                                );
                            });
                    });
                    ui.add_space(8.0);
                    if ui.add(primary_button("Browse…", Vec2::new(110.0, 36.0))).clicked() {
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
                });
            }
            1 => {
                ui.label(RichText::new("Pick your controller").size(14.0).strong().color(INK));
                ui.add_space(4.0);
                ui.label(
                    RichText::new("Select the joystick number used by your controller. Usually 0.")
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
                    ui.add_space(14.0);
                    if ui.add(secondary_button("Check controller", Vec2::new(140.0, 34.0))).clicked() {
                        self.spawn_check_controller();
                    }
                    ui.add_space(8.0);
                    if ui.add(primary_button("Continue", Vec2::new(130.0, 36.0))).clicked() {
                        self.step = 2;
                    }
                });
            }
            _ => {
                ui.label(RichText::new("Confirm and play").size(14.0).strong().color(INK));
                ui.add_space(4.0);
                let bin_display = self
                    .bin
                    .as_ref()
                    .map(|p| p.display().to_string())
                    .unwrap_or_default();
                ui.label(
                    RichText::new(format!("Bin:\n{bin_display}\nController slot: {}", self.slot))
                        .size(13.0)
                        .color(MUTED),
                );
            }
        }
    }

    fn draw_content(&mut self, ctx: &egui::Context) {
        egui::CentralPanel::default()
            .frame(egui::Frame::default().fill(BG))
            .show(ctx, |ui| {
                ui.add_space(24.0);
                ui.horizontal(|ui| {
                    ui.add_space(46.0);
                    ui.vertical(|ui| {
                        ui.set_width(608.0);
                        ui.label(
                            RichText::new(self.status_text())
                                .size(14.0)
                                .strong()
                                .color(PURPLE),
                        );
                        ui.add_space(6.0);
                        ui.label(
                            RichText::new("Unlock everything in one click.")
                                .size(30.0)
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
                        ui.add_space(22.0);

                        self.draw_step_body(ui);
                        ui.add_space(18.0);

                        let enabled = self.step != 0 || self.bin.is_some();
                        let mut main_clicked = false;
                        ui.horizontal(|ui| {
                            if ui
                                .add_enabled(
                                    enabled,
                                    primary_button("Install + controller", Vec2::new(240.0, 48.0)),
                                )
                                .clicked()
                            {
                                main_clicked = true;
                            }
                        });
                        if main_clicked {
                            match self.step {
                                0 => self.step = 1,
                                1 => self.step = 2,
                                _ => {
                                    if let Some(bin) = &self.bin {
                                        self.modal = Some(Modal::Confirm {
                                            title: "Confirm installation".to_string(),
                                            body: format!(
                                                "Install unlocker + controller support in:\n{}\n\nJoystick number: {}\nExisting files are backed up before replacement.",
                                                bin.display(),
                                                self.slot
                                            ),
                                            action: ConfirmAction::Install,
                                        });
                                    }
                                }
                            }
                        }

                        ui.add_space(22.0);

                        // Recovery card.
                        egui::Frame::default()
                            .fill(Color32::WHITE)
                            .stroke(Stroke::new(1.0_f32, BORDER))
                            .rounding(8.0)
                            .inner_margin(egui::Margin::symmetric(18.0, 12.0))
                            .show(ui, |ui| {
                                ui.set_width(572.0);
                                ui.label(
                                    RichText::new("Recovery").size(14.0).strong().color(INK),
                                );
                                ui.add_space(2.0);
                                ui.label(
                                    RichText::new("Undo or manage a previous installation at any time.")
                                        .size(12.5)
                                        .color(MUTED),
                                );
                                ui.add_space(12.0);
                                ui.horizontal(|ui| {
                                    if ui
                                        .add(secondary_button("Restore a backup", Vec2::new(156.0, 36.0)))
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
                                            Vec2::new(186.0, 36.0),
                                        ))
                                        .clicked()
                                    {
                                        if let Some(modal) = self.start_restore_original() {
                                            self.modal = Some(modal);
                                        }
                                    }
                                    ui.add_space(8.0);
                                    if ui
                                        .add(secondary_button("Disable unlocker", Vec2::new(186.0, 36.0)))
                                        .clicked()
                                    {
                                        if let Some(modal) = self.start_disable() {
                                            self.modal = Some(modal);
                                        }
                                    }
                                });
                            });

                        ui.add_space(14.0);
                        ui.label(
                            RichText::new("No drivers are installed. The supplied DLL is unsigned.")
                                .size(11.5)
                                .color(MUTED),
                        );
                    });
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
                                .fill(if *error { DANGER } else { PURPLE })
                                .rounding(6.0)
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
        .fill(PURPLE)
        .rounding(8.0)
        .min_size(size)
}

fn secondary_button(text: &str, size: Vec2) -> egui::Button<'static> {
    egui::Button::new(RichText::new(text.to_string()).color(INK).size(14.0))
        .fill(Color32::WHITE)
        .stroke(Stroke::new(1.0_f32, BORDER))
        .rounding(8.0)
        .min_size(size)
}

pub fn run() {
    let options = eframe::NativeOptions {
        viewport: egui::ViewportBuilder::default()
            .with_inner_size([1000.0, 660.0])
            .with_resizable(false)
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
