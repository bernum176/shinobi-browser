from pathlib import Path
import sys

gui = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("ports/servoshell/desktop/gui.rs")
source = gui.read_text(encoding="utf-8")
original = source

def replace_once(old, new, label):
    global source
    count = source.count(old)
    if count != 1:
        raise SystemExit(f"STOP: expected exactly one {label} anchor, found {count}. No file was changed.")
    source = source.replace(old, new, 1)

replace_once(
    "pub struct Gui {\n",
    """#[derive(Clone, Debug)]
struct Bookmark {
    title: String,
    url: String,
}

pub struct Gui {
""",
    "Gui struct declaration",
)

replace_once(
    "    location: String,\n",
    "    location: String,\n\n    /// Persistent bookmarks shown in Shinobi's native bookmarks bar.\n    bookmarks: Vec<Bookmark>,\n",
    "Gui location field",
)

replace_once(
    "            location: initial_url.to_string(),\n",
    "            location: initial_url.to_string(),\n            bookmarks: Self::load_bookmarks(),\n",
    "Gui constructor location initialization",
)

replace_once(
    "            location_dirty,\n            favicon_textures,\n",
    "            location_dirty,\n            bookmarks,\n            favicon_textures,\n",
    "Gui update field destructuring",
)

helpers = r'''
    fn bookmark_storage_path() -> Option<std::path::PathBuf> {
        if let Some(app_data) = std::env::var_os("APPDATA") {
            return Some(std::path::PathBuf::from(app_data).join("Shinobi").join("bookmarks.tsv"));
        }
        std::env::var_os("HOME").map(|home| {
            std::path::PathBuf::from(home)
                .join(".config")
                .join("Shinobi")
                .join("bookmarks.tsv")
        })
    }

    fn load_bookmarks() -> Vec<Bookmark> {
        let Some(path) = Self::bookmark_storage_path() else {
            return Vec::new();
        };
        let Ok(contents) = std::fs::read_to_string(path) else {
            return Vec::new();
        };

        let mut seen = HashSet::new();
        contents
            .lines()
            .filter_map(|line| {
                let (title, address) = line.split_once('\t')?;
                let parsed = Url::parse(address).ok()?;
                if !matches!(parsed.scheme(), "http" | "https") || !seen.insert(address.to_owned()) {
                    return None;
                }
                Some(Bookmark {
                    title: if title.trim().is_empty() {
                        parsed.host_str().unwrap_or(address).to_owned()
                    } else {
                        title.to_owned()
                    },
                    url: address.to_owned(),
                })
            })
            .collect()
    }

    fn save_bookmarks(bookmarks: &[Bookmark]) {
        let Some(path) = Self::bookmark_storage_path() else {
            warn!("Could not determine a Shinobi bookmarks storage directory.");
            return;
        };
        let Some(parent) = path.parent() else {
            return;
        };
        if let Err(error) = std::fs::create_dir_all(parent) {
            warn!("Could not create Shinobi bookmarks directory: {error}");
            return;
        }

        let contents = bookmarks
            .iter()
            .map(|bookmark| {
                let title = bookmark.title.replace('\t', " ").replace('\r', " ").replace('\n', " ");
                format!("{title}\t{}\n", bookmark.url)
            })
            .collect::<String>();
        if let Err(error) = std::fs::write(path, contents) {
            warn!("Could not save Shinobi bookmarks: {error}");
        }
    }

    fn home_icon_button(ui: &mut egui::Ui) -> egui::Response {
        let (rect, response) = ui.allocate_exact_size(Vec2::new(30.0, 28.0), egui::Sense::click());
        let color = if response.hovered() {
            egui::Color32::from_rgb(244, 112, 55)
        } else {
            ui.visuals().text_color()
        };
        let stroke = egui::Stroke::new(1.8, color);
        let roof = egui::pos2(rect.center().x, rect.top() + 4.0);
        let left = egui::pos2(rect.left() + 5.0, rect.center().y + 1.0);
        let right = egui::pos2(rect.right() - 5.0, rect.center().y + 1.0);
        let wall_bottom = rect.bottom() - 3.0;
        let left_bottom = egui::pos2(left.x, wall_bottom);
        let right_bottom = egui::pos2(right.x, wall_bottom);
        let painter = ui.painter();
        painter.line_segment([roof, left], stroke);
        painter.line_segment([roof, right], stroke);
        painter.line_segment([left, left_bottom], stroke);
        painter.line_segment([right, right_bottom], stroke);
        painter.line_segment([left_bottom, right_bottom], stroke);
        painter.line_segment(
            [
                egui::pos2(rect.center().x, wall_bottom),
                egui::pos2(rect.center().x, rect.center().y + 5.0),
            ],
            stroke,
        );
        response.on_hover_text("Home")
    }

'''
replace_once(
    "    /// Create a frameless button with square sizing, as used in the toolbar.\n",
    helpers + "    /// Create a frameless button with square sizing, as used in the toolbar.\n",
    "toolbar helper insertion point",
)

replace_once(
    """                            let home_button =
                                ui.add(Gui::toolbar_button("⌂")).on_hover_text("Home");
""",
    """                            let home_button = Gui::home_icon_button(ui);
""",
    "old text Home icon",
)

bookmark_toolbar = r'''                            if let Some(webview) = window.active_webview() {
                                if let Some(url) = webview.url() {
                                    if matches!(url.scheme(), "http" | "https") {
                                        let address = url.to_string();
                                        let already_saved = bookmarks.iter().any(|item| item.url == address);
                                        let button = ui
                                            .add(Gui::toolbar_button(if already_saved { "★" } else { "☆" }))
                                            .on_hover_text(if already_saved {
                                                "Remove bookmark"
                                            } else {
                                                "Bookmark this page"
                                            });
                                        if button.clicked() {
                                            if already_saved {
                                                bookmarks.retain(|item| item.url != address);
                                            } else {
                                                let title = webview
                                                    .page_title()
                                                    .filter(|title| !title.trim().is_empty())
                                                    .unwrap_or_else(|| {
                                                        url.host_str().unwrap_or(url.as_str()).to_owned()
                                                    });
                                                bookmarks.push(Bookmark { title, url: address });
                                            }
                                            Self::save_bookmarks(bookmarks);
                                        }
                                    }
                                }
                            }
'''
replace_once(
    """                            if home_button.clicked() {
                                *location_dirty = false;
                                window.queue_user_interface_command(UserInterfaceCommand::Go(
                                    "https://shinobi-browser.pages.dev".into(),
                                ));
                            }
""",
    """                            if home_button.clicked() {
                                *location_dirty = false;
                                window.queue_user_interface_command(UserInterfaceCommand::Go(
                                    "https://shinobi-browser.pages.dev".into(),
                                ));
                            }
""" + bookmark_toolbar,
    "Home button action",
)

bookmarks_bar = r'''                let bookmark_items = bookmarks.clone();
                let mut remove_bookmark: Option<String> = None;
                Panel::top("shinobi-bookmarks").show(ctx, |ui| {
                    ui.set_min_height(30.0);
                    ui.set_max_height(30.0);
                    ui.horizontal(|ui| {
                        ui.label(
                            egui::RichText::new("BOOKMARKS")
                                .size(10.0)
                                .strong()
                                .color(egui::Color32::from_rgb(132, 137, 149)),
                        );
                        ui.add_space(8.0);
                        egui::ScrollArea::horizontal()
                            .scroll_bar_visibility(egui::scroll_area::ScrollBarVisibility::AlwaysHidden)
                            .show(ui, |ui| {
                                for bookmark in &bookmark_items {
                                    let title = if bookmark.title.chars().count() > 24 {
                                        format!("{}…", bookmark.title.chars().take(23).collect::<String>())
                                    } else {
                                        bookmark.title.clone()
                                    };
                                    if ui
                                        .add(Gui::toolbar_button(&title))
                                        .on_hover_text(&bookmark.url)
                                        .clicked()
                                    {
                                        *location_dirty = false;
                                        window.queue_user_interface_command(
                                            UserInterfaceCommand::Go(bookmark.url.clone()),
                                        );
                                    }
                                    if ui.small_button("×").on_hover_text("Remove bookmark").clicked() {
                                        remove_bookmark = Some(bookmark.url.clone());
                                    }
                                }
                            });
                        if bookmark_items.is_empty() {
                            ui.label(
                                egui::RichText::new("Save pages with the ☆ button")
                                    .size(11.0)
                                    .color(egui::Color32::from_rgb(112, 117, 129)),
                            );
                        }
                    });
                });
                if let Some(address) = remove_bookmark {
                    bookmarks.retain(|bookmark| bookmark.url != address);
                    Self::save_bookmarks(bookmarks);
                }

'''
replace_once(
    '                let outer = Panel::top("tabs").show(ctx, |ui| {\n',
    bookmarks_bar + '                let outer = Panel::top("tabs").show(ctx, |ui| {\n',
    "tabs panel insertion point",
)

if source == original:
    raise SystemExit("STOP: no changes were produced.")
gui.write_text(source, encoding="utf-8", newline="\n")
print(f"Updated {gui}: native Home vector icon and persistent bookmarks are installed.")
print("Bookmarks file: %APPDATA%\\Shinobi\\bookmarks.tsv")
