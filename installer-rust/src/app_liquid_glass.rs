// Liquid Glass design variant - iOS 17+/macOS Sonoma+ style
// Frosted glass panels, vibrant accents, subtle depth layers

use std::path::PathBuf;
use rfd::FileDialog;
use egui::{Color32, Vec2, Align2, FontId, Stroke, RichText, Sense, Layout, Margin, InnerResponse, Align};

use crate::core;

const PICKER_TITLE: &str =
    "Select your game folder or its bin folder (containing larp.exe), or the folder containing MiniXS.exe.";

// Liquid Glass color palette
const GLASS_BG: Color32 = Color32::from_rgba_premultiplied(20, 20, 30, 200);        // Deep frosted glass
const GLASS_CARD: Color32 = Color32::from_rgba_premultiplied(30, 30, 45, 220);       // Card glass
const GLASS_HOVER: Color32 = Color32::from_rgba_premultiplied(60, 60, 90, 230);      // Hover glass
const GLASS_BORDER: Color32 = Color32::from_rgba_premultiplied(255, 255, 255, 40);   // Glass border
const GLASS_BORDER_BRIGHT: Color32 = Color32::from_rgba_premultiplied(255, 255, 255, 80);

const VIOLET_DEEP: Color32 = Color32::from_rgb(88, 28, 135);    // Primary
const VIOLET: Color32 = Color32::from_rgb(124, 58, 237);
const VIOLET_LIGHT: Color32 = Color32::from_rgb(167, 119, 255);
const VIOLET_GLOW: Color32 = Color32::from_rgba_premultiplied(167, 119, 255, 60);

const CYAN: Color32 = Color32::from_rgb(0, 212, 255);           // Accent
const EMERALD: Color32 = Color32::from_rgb(16, 185, 129);
const AMBER: Color32 = Color32::from_rgb(245, 158, 11);

const INK: Color32 = Color32::from_rgb(250, 250, 255);
const INK_DIM: Color32 = Color32::from_rgb(180, 180, 200);
const INK_MUTED: Color32 = Color32::from_rgb(120, 120, 140);

const STEP_CIRCLE: f32 = 28.0;
const CARD_RADIUS: f32 = 16.0;
const PANEL_RADIUS: f32 = 20.0;

const STEPS: &[(&str, &str)] = &[
    ("Game", "Pick your game folder or bin folder"),
    ("Controller", "Choose joystick number"),
    ("Confirm", "Review and install"),
];

#[derive(Clone, Copy, PartialEq)]
enum ModalIntent { None, Close, Confirm }

enum Modal {
    Message { title: String, body: String, _error: bool },
    Confirm { title: String, body: String, action: ConfirmAction },
}

enum ConfirmAction {
    Install,
    RestoreBackup { bin: PathBuf, backup: PathBuf },
    RestoreOriginal { bin: PathBuf },
    Disable { bin: PathBuf },
    RestoreLarpExe { bin: PathBuf },
    RestoreMinixsExe { bin: PathBuf },
}

struct InstallerApp {
    step: usize,
    bin: Option<PathBuf>,
    bin_text: String,
    bin_found_auto: bool,
    auto_checked: bool,
    slot: u32,
    modal: Option<Modal>,
    exe_name: Option<String>,
    runner: core::RunnerKind,
    larp_state: core::LarpExeState,
    minixs_state: core::MiniXsExeState,
    hover_card: Option<usize>,
    progress: f32,
}

impl InstallerApp {
    fn new(cc: &eframe::CreationContext<'_>) -> Self {
        let mut visuals = egui::Visuals::dark();
        visuals.panel_fill = Color32::TRANSPARENT;
        visuals.window_fill = GLASS_CARD;
        visuals.extreme_bg_color = Color32::TRANSPARENT;
        visuals.override_text_color = Some(INK);
        visuals.window_rounding = PANEL_RADIUS.into();
        visuals.window_shadow = egui::Shadow::NONE;
        cc.egui_ctx.set_visuals(visuals);

        // Use default fonts (family_and_size removed - incompatible with egui 0.29)
        cc.egui_ctx.set_fonts(egui::FontDefinitions::default());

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
            minixs_state: core::MiniXsExeState::NoExe,
            hover_card: None,
            progress: 0.0,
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
                    format!("{text}  ✨")
                } else {
                    text
                }
            }
            None => {
                self.exe_name = None;
                self.runner = core::RunnerKind::Unknown;
                self.larp_state = core::LarpExeState::NoExe;
                self.minixs_state = core::MiniXsExeState::NoExe;
                "No folder selected".to_string()
            }
        };
    }

    fn status_text(&self) -> &'static str {
        match self.step {
            0 => "Step 1 — Game",
            1 => "Step 2 — Controller",
            _ => "Step 3 — Confirm",
        }
    }

    fn compat_line(&self) -> Option<(String, Color32)> {
        self.bin.as_ref()?;
        let exe = self.exe_name.clone().unwrap_or_else(|| "no game executable found".to_string());
        Some(match self.runner {
            core::RunnerKind::Gimzzy => (
                format!("{}  •  Gimzzy runner  •  unlock + controller", exe),
                EMERALD,
            ),
            core::RunnerKind::LarpCity => (
                format!("{}  •  LarpCity runner  •  larp.exe patch + controller", exe),
                VIOLET_LIGHT,
            ),
            core::RunnerKind::MiniXs => (
                format!("{}  •  MiniXS/MiniVI  •  exe patch + controller", exe),
                CYAN,
            ),
            core::RunnerKind::Unknown => match self.larp_state {
                core::LarpExeState::Unpatched | core::LarpExeState::Patched => (
                    format!("{}  •  LarpCity-style  •  larp.exe patch + controller", exe),
                    VIOLET_LIGHT,
                ),
                _ => (format!("{}", exe), INK_MUTED),
            },
        })
    }

    fn pick_bin(&self) -> Result<Option<PathBuf>, String> {
        let mut dialog = FileDialog::new().set_title(PICKER_TITLE);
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
        let _ = std::env::current_exe().and_then(|exe| {
            std::process::Command::new(exe)
                .arg("--check-controller")
                .creation_flags(CREATE_NEW_CONSOLE)
                .spawn()
                .map_err(std::io::Error::into)
        });
    }

    fn start_restore_backup(&self) -> Option<Modal> {
        let bin = match self.pick_bin() {
            Ok(Some(bin)) => bin,
            Ok(None) => return None,
            Err(e) => return Some(Modal::error("Invalid folder", e)),
        };
        let Some(backup) = FileDialog::new()
            .set_title("Select an XInput backup to restore")
            .set_directory(&bin)
            .pick_file()
        else { return None };
        Some(Modal::Confirm {
            title: "Restore backup".into(),
            body: format!("Restore?\n{}\n\nCurrent DLL backed up first.", backup.display()),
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
            title: "Restore unlocker".into(),
            body: format!("Restore supplied unlocker in:\n{}\n\nCurrent DLL backed up; controller disabled.", bin.display()),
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
            title: "Disable unlocker".into(),
            body: format!("Disable in:\n{}\n\nDLL saved as backup.", bin.display()),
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
            return Some(Modal::error("No backup", "No larp.exe backup found.".to_string()));
        };
        Some(Modal::Confirm {
            title: "Restore larp.exe".into(),
            body: format!("Restore original larp.exe:\n{}\n\nBackup:\n{}\n\nPatched exe backed up first.", bin.display(), backup.display()),
            action: ConfirmAction::RestoreLarpExe { bin },
        })
    }

    fn start_restore_minixs_exe(&self) -> Option<Modal> {
        let bin = match self.pick_bin() {
            Ok(Some(bin)) => bin,
            Ok(None) => return None,
            Err(e) => return Some(Modal::error("Invalid folder", e)),
        };
        let Some(backup) = core::find_latest_minixs_backup(&bin) else {
            return Some(Modal::error("No backup", "No MiniXS.exe / MiniVI.exe backup found.".to_string()));
        };
        Some(Modal::Confirm {
            title: "Restore MiniXS.exe".into(),
            body: format!("Restore original MiniXS.exe:\n{}\n\nBackup:\n{}\n\nPatched exe backed up first.", bin.display(), backup.display()),
            action: ConfirmAction::RestoreMinixsExe { bin },
        })
    }

    fn execute_confirm(&mut self, action: ConfirmAction) {
        match action {
            ConfirmAction::Install => self.do_install(),
            ConfirmAction::RestoreBackup { bin, backup } => {
                self.modal = Some(match core::restore_xinput(&bin, &backup) {
                    Ok(r) => Modal::message("Ultimate + Vintage", r, false),
                    Err(e) => Modal::error("Restore failed", e),
                });
            }
            ConfirmAction::RestoreOriginal { bin } => {
                self.modal = Some(match core::install_xinput(&bin) {
                    Ok(r) => Modal::message("Ultimate + Vintage", r, false),
                    Err(e) => Modal::error("Restore failed", e),
                });
            }
            ConfirmAction::Disable { bin } => {
                self.modal = Some(match core::disable_xinput(&bin) {
                    Ok(r) => Modal::message("Ultimate + Vintage", r, false),
                    Err(e) => Modal::error("Disable failed", e),
                });
            }
            ConfirmAction::RestoreLarpExe { bin } => {
                self.modal = Some(match core::restore_larp_exe_backup(&bin) {
                    Ok(r) => Modal::message("Ultimate + Vintage", format!("Original larp.exe restored.\nSHA-256: {}\n\nRe-run Install to patch again.", r.sha256_after), false),
                    Err(e) => Modal::error("Restore failed", e.to_string()),
                });
            }
            ConfirmAction::RestoreMinixsExe { bin } => {
                self.modal = Some(match core::restore_minixs_backup(&bin) {
                    Ok(r) => Modal::message("Ultimate + Vintage", format!("Original MiniXS.exe restored.\nSHA-256: {}\n\nRe-run Install to patch again.", r.sha256_after), false),
                    Err(e) => Modal::error("Restore failed", e.to_string()),
                });
            }
        }
    }

    fn do_install(&mut self) {
        let Some(bin) = self.bin.clone() else {
            self.modal = Some(Modal::error("Missing", "Choose game folder first.".to_string()));
            return;
        };
        let runner = self.runner;
        let larp_state = self.larp_state;
        let minixs_state = self.minixs_state;
        self.step = 0;
        self.bin = None;
        self.bin_found_auto = false;
        self.refresh_bin_text();
        match core::install_controller_beta(&bin, self.slot) {
            Ok(mut result) => {
                if runner == core::RunnerKind::LarpCity || larp_state == core::LarpExeState::Unpatched {
                    match core::patch_larpcity_exe(&bin) {
                        Ok(r) if r.already_patched => result.push_str("\n\nlarp.exe already patched for LarpCity."),
                        Ok(r) => { result.push_str(&format!("\n\nlarp.exe patched for LarpCity.\nBackup: {}", r.backup.as_ref().map(|b| b.display().to_string()).unwrap_or("—".to_string()))); },
                        Err(e) => result.push_str(&format!("\n\nlarp.exe patch failed: {e}")),
                    }
                }
                if runner == core::RunnerKind::MiniXs || minixs_state == core::MiniXsExeState::Unpatched {
                    match core::patch_minixs_exe(&bin) {
                        Ok(r) if r.already_patched => result.push_str("\n\nMiniXS.exe already patched."),
                        Ok(r) => { result.push_str(&format!("\n\nMiniXS.exe patched.\nBackup: {}", r.backup.as_ref().map(|b| b.display().to_string()).unwrap_or("—".to_string()))); },
                        Err(e) => result.push_str(&format!("\n\nMiniXS.exe patch failed: {e}")),
                    }
                }
                self.modal = Some(Modal::message("Ultimate + Vintage", result, false));
            }
            Err(e) => self.modal = Some(Modal::error("Install failed", e)),
        }
    }

    fn glass_card(&self, ui: &mut egui::Ui, id: usize, content: impl FnOnce(&mut egui::Ui)) -> InnerResponse<()> {
        let rect = ui.available_rect_before_wrap();
        let (_alloc_rect, resp) = ui.allocate_at_least(rect.size(), Sense::hover());
        let hovered = resp.hovered();
        
        let painter = ui.painter();
        let card_rect = resp.rect.shrink(4.0);
        
        let base_color = if hovered { GLASS_HOVER } else { GLASS_CARD };
        painter.rect_filled(card_rect, CARD_RADIUS, base_color);
        
        let border_color = if hovered { GLASS_BORDER_BRIGHT } else { GLASS_BORDER };
        painter.rect_stroke(card_rect, CARD_RADIUS, Stroke::new(1.0_f32, border_color));
        
        if hovered {
            painter.rect_stroke(card_rect.expand(1.0), CARD_RADIUS + 1.0, Stroke::new(2.0_f32, VIOLET_GLOW));
        }

        let mut inner_ui = ui.new_child(egui::UiBuilder::new().max_rect(card_rect.shrink(16.0)).layout(Layout::top_down(Align::Center)));
        content(&mut inner_ui);
        InnerResponse::new((), resp)
    }

    fn step_indicator(&self, ui: &mut egui::Ui, index: usize) {
        let current = index == self.step;
        let done = index < self.step;
        let (title, desc) = STEPS[index];
        
        let circle_size = STEP_CIRCLE;
        let (rect, _) = ui.allocate_exact_size(Vec2::new(circle_size, circle_size), Sense::click());
        let painter = ui.painter();
        let center = rect.center();
        
        if current {
            painter.circle_filled(center, circle_size * 0.55, VIOLET);
            painter.circle_stroke(center, circle_size * 0.55, Stroke::new(2.0_f32, VIOLET_LIGHT));
        } else if done {
            painter.circle_filled(center, circle_size * 0.5, EMERALD);
        } else {
            painter.circle_stroke(center, circle_size * 0.5, Stroke::new(2.0_f32, VIOLET));
        }
        
        painter.text(center, Align2::CENTER_CENTER, (index + 1).to_string(),
            FontId::proportional(14.0_f32).into(), if current { INK } else if done { INK } else { VIOLET_LIGHT });
        
        ui.add_space(8.0);
        ui.vertical(|ui| {
            ui.set_width(180.0);
            ui.label(RichText::new(title).size(15.0).strong().color(if current { INK } else if done { VIOLET_LIGHT } else { INK_MUTED }));
            ui.label(RichText::new(desc).size(12.0).color(INK_MUTED));
        });
    }

    fn primary_button(&self, ui: &mut egui::Ui, text: &str, size: Vec2) -> egui::Response {
        let (rect, resp) = ui.allocate_exact_size(size, Sense::click());
        let hovered = resp.hovered();
        let painter = ui.painter();
        
        let start = VIOLET;
        let end = VIOLET_LIGHT;
        let mid = Color32::from_rgb((start.r() as u8 + end.r() as u8) / 2, 
                                     (start.g() as u8 + end.g() as u8) / 2, 
                                     (start.b() as u8 + end.b() as u8) / 2);
        
        painter.rect_filled(rect, 12.0, if hovered { mid } else { start });
        painter.rect_stroke(rect, 12.0, Stroke::new(1.0_f32, GLASS_BORDER_BRIGHT));
        if hovered {
            painter.rect_stroke(rect.expand(2.0), 14.0, Stroke::new(3.0_f32, VIOLET_GLOW));
        }
        
        painter.text(rect.center(), Align2::CENTER_CENTER, text, FontId::proportional(15.0_f32), INK);
        resp
    }

    fn secondary_button(&self, ui: &mut egui::Ui, text: &str, size: Vec2, color: Color32) -> egui::Response {
        let (rect, resp) = ui.allocate_exact_size(size, Sense::click());
        let hovered = resp.hovered();
        let painter = ui.painter();
        
        let bg = if hovered { GLASS_HOVER } else { GLASS_CARD };
        painter.rect_filled(rect, 10.0, bg);
        painter.rect_stroke(rect, 10.0, Stroke::new(1.5_f32, color));
        
        painter.text(rect.center(), Align2::CENTER_CENTER, text, FontId::proportional(14.0_f32), color);
        resp
    }

    fn draw_modal(&mut self, ctx: &egui::Context) {
        if let Some(modal) = &self.modal {
            let intent = match modal {
                Modal::Message { title, body, _error } => {
                    let mut intent = ModalIntent::None;
                    egui::Window::new(title)
                        .anchor(Align2::CENTER_CENTER, [0.0, 0.0])
                        .collapsible(false)
                        .resizable(false)
                        .frame(egui::Frame::window(&ctx.style()).fill(GLASS_CARD).stroke(Stroke::new(1.0_f32, GLASS_BORDER)).rounding(PANEL_RADIUS))
                        .show(ctx, |ui| {
                            ui.scope(|ui| {
                                ui.set_width(440.0);
                                ui.set_min_height(120.0);
                                ui.vertical_centered(|ui| {
                                    ui.add_space(16.0);
                                    ui.label(RichText::new(body).size(14.0).color(INK));
                                    ui.add_space(24.0);
                                    let btn = self.primary_button(ui, "OK", Vec2::new(120.0, 40.0));
                                    if btn.clicked() { intent = ModalIntent::Close; }
                                });
                            });
                        });
                    intent
                }
                Modal::Confirm { title, body, action: _ } => {
                    let mut intent = ModalIntent::None;
                    let action_clone = match modal {
                        Modal::Confirm { action, .. } => action.clone(),
                        _ => unreachable!(),
                    };
                    egui::Window::new(title)
                        .anchor(Align2::CENTER_CENTER, [0.0, 0.0])
                        .collapsible(false)
                        .resizable(false)
                        .frame(egui::Frame::window(&ctx.style()).fill(GLASS_CARD).stroke(Stroke::new(1.0_f32, GLASS_BORDER)).rounding(PANEL_RADIUS))
                        .show(ctx, |ui| {
                            ui.scope(|ui| {
                                ui.set_width(440.0);
                                ui.vertical_centered(|ui| {
                                    ui.add_space(16.0);
                                    ui.label(RichText::new(body).size(14.0).color(INK));
                                    ui.add_space(24.0);
                                    ui.horizontal(|ui| {
                                        let cancel = self.secondary_button(ui, "Cancel", Vec2::new(110.0, 40.0), INK_MUTED);
                                        if cancel.clicked() { intent = ModalIntent::Close; }
                                        ui.add_space(12.0);
                                        let confirm = self.primary_button(ui, action_clone.label(), Vec2::new(110.0, 40.0));
                                        if confirm.clicked() { intent = ModalIntent::Confirm; }
                                    });
                                });
                            });
                        });
                    intent
                }
            };
            
            if intent == ModalIntent::Close {
                self.modal = None;
            } else if intent == ModalIntent::Confirm {
                if let Modal::Confirm { action, .. } = self.modal.take().unwrap() {
                    self.execute_confirm(action);
                }
            }
        }
    }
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

impl Modal {
    fn message(title: &str, body: String, _error: bool) -> Modal {
        Modal::Message { title: title.to_string(), body, _error: false }
    }
    fn error(title: &str, body: String) -> Modal {
        Self::message(title, body, true)
    }
}

impl eframe::App for InstallerApp {
    fn update(&mut self, ctx: &egui::Context, _frame: &mut eframe::Frame) {
        ctx.request_repaint_after(std::time::Duration::from_millis(16));
        
        egui::CentralPanel::default()
            .frame(egui::Frame::default().fill(Color32::from_rgb(10, 8, 20)).inner_margin(0.0))
            .show(ctx, |ui| {
                let screen_rect = ui.max_rect();
                
                let painter = ui.painter();
                let time = ctx.input(|i| i.time);
                let pulse = ((time * 0.8).sin() * 0.1 + 0.9) as f32;
                
                painter.rect_filled(screen_rect, 0.0, Color32::from_rgb(10, 8, 20));
                
                let orb1 = egui::pos2(screen_rect.width() * 0.15, screen_rect.height() * 0.2);
                let orb2 = egui::pos2(screen_rect.width() * 0.85, screen_rect.height() * 0.75);
                painter.circle_filled(orb1, 300.0, Color32::from_rgba_premultiplied(124, 58, 237, (30.0 * pulse) as u8));
                painter.circle_filled(orb2, 250.0, Color32::from_rgba_premultiplied(0, 212, 255, (20.0 * pulse) as u8));
                
                ui.vertical_centered(|ui| {
                    ui.add_space(40.0);
                    
                    ui.label(RichText::new("ULTIMATE + VINTAGE").size(14.0).strong().color(VIOLET_LIGHT));
                    ui.add_space(4.0);
                    ui.label(RichText::new("Unlocker").size(36.0).strong().color(INK));
                    ui.add_space(6.0);
                    ui.label(RichText::new("Ultimate Edition + Vintage Vice City Pack with controller support").size(14.0).color(INK_MUTED));
                    ui.add_space(32.0);
                    
                    ui.horizontal(|ui| {
                        for i in 0..STEPS.len() {
                            self.step_indicator(ui, i);
                            if i + 1 < STEPS.len() { ui.add_space(32.0); }
                        }
                    });
                    
                    ui.add_space(24.0);
                    
                    egui::Frame::default()
                        .fill(GLASS_CARD)
                        .stroke(Stroke::new(1.0_f32, GLASS_BORDER))
                        .rounding(PANEL_RADIUS)
                        .inner_margin(Margin::symmetric(32.0, 24.0))
                        .show(ui, |ui| {
                            ui.set_max_width(640.0);
                            ui.vertical_centered(|ui| {
                                self.draw_step_body(ui);
                            });
                        });
                    
                    ui.add_space(24.0);
                    
                    if self.bin.is_some() {
                        egui::Frame::default()
                            .fill(GLASS_CARD)
                            .stroke(Stroke::new(1.0_f32, GLASS_BORDER))
                            .rounding(PANEL_RADIUS)
                            .inner_margin(Margin::symmetric(24.0, 20.0))
                            .show(ui, |ui| {
                                ui.set_max_width(640.0);
                                ui.label(RichText::new("Recovery").size(14.0).strong().color(VIOLET_LIGHT));
                                ui.add_space(12.0);
                                
                                ui.horizontal_wrapped(|ui| {
                                    if self.secondary_button(ui, "Restore backup", Vec2::new(150.0, 36.0), VIOLET_LIGHT).clicked() {
                                        if let Some(m) = self.start_restore_backup() { self.modal = Some(m); }
                                    }
                                    ui.add_space(8.0);
                                    if self.secondary_button(ui, "Restore unlocker", Vec2::new(150.0, 36.0), VIOLET_LIGHT).clicked() {
                                        if let Some(m) = self.start_restore_original() { self.modal = Some(m); }
                                    }
                                    ui.add_space(8.0);
                                    if self.secondary_button(ui, "Disable unlocker", Vec2::new(150.0, 36.0), AMBER).clicked() {
                                        if let Some(m) = self.start_disable() { self.modal = Some(m); }
                                    }
                                });
                                
                                if self.runner == core::RunnerKind::LarpCity {
                                    ui.add_space(8.0);
                                    if self.secondary_button(ui, "Restore original larp.exe", Vec2::new(220.0, 36.0), CYAN).clicked() {
                                        if let Some(m) = self.start_restore_larp_exe() { self.modal = Some(m); }
                                    }
                                }
                                if self.runner == core::RunnerKind::MiniXs {
                                    ui.add_space(8.0);
                                    if self.secondary_button(ui, "Restore original MiniXS.exe", Vec2::new(220.0, 36.0), CYAN).clicked() {
                                        if let Some(m) = self.start_restore_minixs_exe() { self.modal = Some(m); }
                                    }
                                }
                                
                                ui.add_space(16.0);
                                ui.label(RichText::new("No drivers installed. The supplied DLL is unsigned — review safety before installing.").size(11.0).color(INK_MUTED));
                            });
                    }
                    
                    ui.add_space(40.0);
                    ui.label(RichText::new(format!("v{}", env!("CARGO_PKG_VERSION"))).size(11.0).color(INK_MUTED));
                });
            });
        
        self.draw_modal(ctx);
    }
}

impl InstallerApp {
    fn draw_step_body(&mut self, ui: &mut egui::Ui) {
        match self.step {
            0 => self.draw_step_game(ui),
            1 => self.draw_step_controller(ui),
            _ => self.draw_step_confirm(ui),
        }
    }

    fn draw_step_game(&mut self, ui: &mut egui::Ui) {
        ui.label(RichText::new("Game Folder").size(18.0).strong().color(INK));
        ui.add_space(4.0);
        ui.label(RichText::new("Pick your game folder or its bin folder — e.g. …\\Larp or …\\Larp\\bin. MiniXS: pick folder containing MiniXS.exe.").size(13.0).color(INK_MUTED));
        ui.add_space(16.0);
        
        let path_rect = ui.allocate_at_least(Vec2::new(ui.available_width(), 48.0), Sense::hover()).0;
        let painter = ui.painter();
        painter.rect_filled(path_rect, 10.0, GLASS_BG);
        painter.rect_stroke(path_rect, 10.0, Stroke::new(1.0_f32, GLASS_BORDER));
        ui.allocate_ui_at_rect(path_rect.shrink(12.0), |ui| {
            ui.label(RichText::new(&self.bin_text).size(13.0).monospace().color(INK));
        });
        
        ui.add_space(16.0);
        
        ui.horizontal_wrapped(|ui| {
            if self.primary_button(ui, "Browse…", Vec2::new(140.0, 44.0)).clicked() {
                match self.pick_bin() {
                    Ok(Some(path)) => { self.bin = Some(path); self.bin_found_auto = false; self.refresh_bin_text(); }
                    Ok(None) => {}
                    Err(e) => { self.modal = Some(Modal::error("Invalid folder", e)); }
                }
            }
            ui.add_space(12.0);
            if let Some((text, color)) = self.compat_line() {
                ui.vertical_centered(|ui| {
                    ui.label(RichText::new(text).size(13.0).color(color));
                });
            }
        });
    }

    fn draw_step_controller(&mut self, ui: &mut egui::Ui) {
        ui.label(RichText::new("Controller").size(18.0).strong().color(INK));
        ui.add_space(4.0);
        ui.label(RichText::new("Joystick number (usually 0). Use Check controller to identify: run it, move sticks, press buttons.").size(13.0).color(INK_MUTED));
        ui.add_space(16.0);
        
        ui.horizontal(|ui| {
            ui.add(egui::DragValue::new(&mut self.slot).speed(1).range(0..=255).prefix("Slot: "));
            ui.add_space(16.0);
            for n in 0..=3u32 {
                let btn = self.secondary_button(ui, &n.to_string(), Vec2::new(44.0, 44.0), if self.slot == n { VIOLET } else { VIOLET });
                if btn.clicked() { self.slot = n; }
                ui.add_space(8.0);
            }
        });
        
        ui.add_space(20.0);
        
        ui.horizontal_wrapped(|ui| {
            if self.secondary_button(ui, "Check controller", Vec2::new(180.0, 44.0), CYAN).clicked() {
                self.spawn_check_controller();
            }
            ui.add_space(12.0);
            ui.vertical_centered(|ui| {
                ui.label(RichText::new("Opens console with live readings. Nothing is saved.").size(12.0).color(INK_MUTED));
            });
        });
    }

    fn draw_step_confirm(&mut self, ui: &mut egui::Ui) {
        ui.label(RichText::new("Confirm & Play").size(18.0).strong().color(INK));
        ui.add_space(16.0);
        
        let bin_display = self.bin.as_ref().map(|p| p.display().to_string()).unwrap_or_default();
        self.summary_row(ui, "Game folder", &bin_display, INK);
        self.summary_row(ui, "Executable", self.exe_name.as_deref().unwrap_or("—"), INK);
        
        let (runner_text, runner_color) = match self.runner {
            core::RunnerKind::Gimzzy => ("Gimzzy runner ✓", EMERALD),
            core::RunnerKind::LarpCity => match self.larp_state {
                core::LarpExeState::Patched => ("LarpCity — larp.exe patched ✓", VIOLET_LIGHT),
                core::LarpExeState::Unpatched => ("LarpCity — will patch larp.exe", VIOLET_LIGHT),
                _ => ("LarpCity — patch unavailable", AMBER),
            },
            core::RunnerKind::MiniXs => match self.minixs_state {
                core::MiniXsExeState::Patched => ("MiniXS/MiniVI — exe patched ✓", CYAN),
                core::MiniXsExeState::Unpatched => ("MiniXS/MiniVI — will patch exe", CYAN),
                _ => ("MiniXS/MiniVI — patch unavailable", AMBER),
            },
            core::RunnerKind::Unknown => match self.larp_state {
                core::LarpExeState::Patched => ("LarpCity-style — larp.exe patched ✓", VIOLET_LIGHT),
                core::LarpExeState::Unpatched => ("LarpCity-style — will patch larp.exe", VIOLET_LIGHT),
                _ => ("Unrecognised build", INK_MUTED),
            },
        };
        self.summary_row(ui, "Runner", runner_text, runner_color);
        self.summary_row(ui, "Controller", &self.slot.to_string(), INK);
        
        if self.runner == core::RunnerKind::LarpCity {
            ui.add_space(8.0);
            let (text, color) = if self.larp_state == core::LarpExeState::Other {
                ("This larp.exe build not recognised for patching — controller only.", AMBER)
            } else {
                ("Setup patches larp.exe (with backup) so content unlocks on LarpCity.", INK_MUTED)
            };
            ui.label(RichText::new(text).size(12.0).color(color));
        }
        if self.runner == core::RunnerKind::MiniXs {
            ui.add_space(8.0);
            let (text, color) = if self.minixs_state == core::MiniXsExeState::Other {
                ("This MiniXS.exe build not recognised for patching — controller only.", AMBER)
            } else {
                ("Setup patches MiniXS.exe (with backup) retargeting license objects.", INK_MUTED)
            };
            ui.label(RichText::new(text).size(12.0).color(color));
        }
        
        ui.add_space(24.0);
        
        if self.primary_button(ui, "Install & Play", Vec2::new(280.0, 52.0)).clicked() {
            self.do_install();
        }
    }

    fn summary_row(&self, ui: &mut egui::Ui, label: &str, value: &str, value_color: Color32) {
        ui.horizontal(|ui| {
            ui.scope(|ui| {
                ui.set_width(120.0);
                ui.label(RichText::new(label).size(13.0).color(INK_MUTED));
            });
            ui.label(RichText::new(value).size(13.0).strong().color(value_color));
        });
        ui.add_space(6.0);
    }
}

pub fn run() {
    let native_options = eframe::NativeOptions {
        viewport: egui::ViewportBuilder::default()
            .with_inner_size([760.0, 880.0])
            .with_min_inner_size([720.0, 800.0])
            .with_title("Ultimate + Vintage Unlocker"),
        ..Default::default()
    };
    eframe::run_native("Ultimate + Vintage Unlocker", native_options, Box::new(|cc| Ok(Box::new(InstallerApp::new(cc))))).unwrap();
}