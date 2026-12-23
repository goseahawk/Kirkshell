import QtQuick
import QtQuick.Layouts
import qs.common
import qs.services

// The language apps use, and how dates, times, numbers and money are
// written (services/Languages.qml). They apply from the next login.
SettingsPage {
    id: page

    title: "Region & Language"
    description: "The language apps show their words in, and how dates, times, numbers and money are written."

    onShown: Languages.load()

    Form {
        FormLabel { text: "Language:" }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            KComboBox {
                Layout.preferredWidth: 420
                popupLayer: page.popupLayer
                enabled: Languages.loaded && !Languages.busy
                value: Languages.currentLanguage
                options: {
                    // (one entry for each language and country; the value
                    // is what LANGUAGE takes, de_DE)
                    const seen = {};
                    const list = [];
                    for (const l of Languages.locales) {
                        if (seen[l.qt] || l.name.indexOf("@") > 0) continue;
                        seen[l.qt] = true;
                        list.push({ text: l.text, value: l.qt, keywords: l.keywords });
                    }
                    const now = Languages.currentLanguage;
                    if (now !== "" && !seen[now]) list.unshift({ text: Languages.textOf(now), value: now });
                    return list;
                }
                onActivated: v => {
                    if (v !== Languages.currentLanguage) Languages.setLanguage(v);
                }
            }
            Note { text: "Apps show their words in it where they have them, else in English." }
        }

        FormLabel { text: "Formats:" }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            KComboBox {
                Layout.preferredWidth: 420
                popupLayer: page.popupLayer
                enabled: Languages.loaded && !Languages.busy
                value: {
                    const l = Languages.find(Languages.currentFormats);
                    return l ? l.name : Languages.currentFormats;
                }
                options: {
                    const list = Languages.locales.map(l => ({ text: l.text, value: l.name, keywords: l.keywords }));
                    const now = Languages.currentFormats;
                    if (now !== "" && !Languages.find(now)) list.unshift({ text: Languages.textOf(now), value: now });
                    return list;
                }
                onActivated: v => {
                    if (Languages.norm(v) !== Languages.norm(Languages.currentFormats)) Languages.setFormats(v);
                }
            }
            Note {
                visible: Languages.currentFormats !== ""
                text: Languages.sample(Languages.currentFormats)
            }
            Note {
                visible: Languages.busy
                text: "Adding it to the computer…"
            }
        }

        Note {
            Layout.columnSpan: 2
            visible: Languages.error !== ""
            text: Languages.error
            color: Theme.negative
        }

        RowLayout {
            Layout.columnSpan: 2
            Layout.topMargin: 6
            visible: Languages.changed
            spacing: 12

            Note {
                Layout.fillWidth: false
                text: "Apps use these from the next time you log in."
            }
            KButton {
                text: "Log Out…"
                icon: "system-log-out"
                onClicked: Session.showLogout("logout")
            }
        }

        Note {
            Layout.columnSpan: 2
            Layout.topMargin: 6
            text: "A format the computer doesn't have yet is added to it first, which asks for an administrator's password. The time can also be 12- or 24-hour whatever the format: see Date & Time."
        }
    }
}
