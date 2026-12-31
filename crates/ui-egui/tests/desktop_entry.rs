//! The Sankasi package ships one desktop entry, no Flatpak manifests: the entry must name
//! the window class, the icon and the PDF type, and ask for startup notification, so the
//! launcher can match the window it opens.

#[test]
fn desktop_entry_names_window_icon_and_type() {
    let entry = include_str!("../../../packaging/linux/sankasi-pdf.desktop");
    let line = |key: &str| entry.lines().find_map(|l| l.strip_prefix(&format!("{key}=")));
    assert_eq!(line("Exec"), Some("sankasi-pdf %F"));
    assert_eq!(line("Icon"), Some("sankasi-pdf"));
    assert_eq!(line("StartupWMClass"), Some("sankasi-pdf"));
    assert_eq!(line("StartupNotify"), Some("true"));
    assert_eq!(line("MimeType"), Some("application/pdf;"));
    assert_eq!(line("Terminal"), Some("false"));
}
