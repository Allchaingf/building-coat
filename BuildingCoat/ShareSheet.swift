//
//  ShareSheet.swift
//  BuildingCoat
//
//  Local-only export: UIActivityViewController bridge, a PDF report renderer
//  and a JSON backup writer. Nothing leaves the device unless the user shares.
//

import SwiftUI
import UIKit

// MARK: - Share sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

// MARK: - Report builder (sections selected by the user)

struct ReportSections: Equatable {
    var coats = true
    var material = true
    var meshBeads = true
    var weather = true
    var cost = true
    var defects = true
    var signoff = true
}

enum ReportBuilder {

    /// Plain-text report — used for "Share Locally" and as the PDF body source.
    static func text(for wall: Wall, sections: ReportSections, units: Units) -> String {
        let cur = wall.cost.symbol
        var out = "BUILDING COAT — FACADE RENDER REPORT\n"
        out += String(repeating: "=", count: 38) + "\n"
        out += "Wall: \(wall.title)\n"
        out += "Substrate: \(wall.substrate.rawValue)   System: \(wall.systemType.rawValue)\n"
        out += "Status: \(wall.status.rawValue)   Priority: \(wall.priority.rawValue)\n"
        out += "Net area: \(fmt(wall.netArea, 2)) \(units.area)   Order area: \(fmt(wall.orderArea, 2)) \(units.area)\n\n"

        if sections.coats {
            out += "COAT SYSTEM\n-----------\n"
            for c in wall.coats.sorted(by: { $0.order < $1.order }) {
                out += "  \(c.order). \(c.kind.rawValue) — \(trimNum(c.thicknessMM)) mm\(c.hasMesh ? "  [mesh]" : "")\n"
            }
            out += "  Total thickness: \(trimNum(wall.totalThicknessMM)) mm\n\n"
        }
        if sections.material {
            out += "MATERIAL PER COAT\n-----------------\n"
            for c in wall.coats.sorted(by: { $0.order < $1.order }) {
                let m = wall.mix(for: c)
                out += "  \(c.kind.rawValue): \(Int(m.kg)) kg → \(m.bags) bag(s)\n"
            }
            out += "  Total: \(Int(wall.totalMixKg)) kg / \(wall.totalBags) bags\n"
            out += "  Primer: \(fmt(wall.primerLitres)) L\n\n"
        }
        if sections.meshBeads {
            out += "MESH & BEADS\n------------\n"
            out += "  Mesh area: \(fmt(wall.meshArea)) \(units.area) (overlap \(trimNum(wall.meshOverlapCM)) cm)\n"
            out += "  Corner patches: \(wall.cornerPatches)   Crack zones: \(wall.crackZones)\n"
            out += "  Corner beads: \(trimNum(wall.beads.cornerBeadsM)) m   Stop beads: \(trimNum(wall.beads.stopBeadsM)) m   Bellcast: \(trimNum(wall.beads.bellcastM)) m\n\n"
        }
        if sections.weather {
            let r = WeatherEngine.evaluate(wall.weather, climate: wall.climate)
            out += "WEATHER WINDOW\n--------------\n"
            out += "  Climate: \(wall.climate.rawValue)   Verdict: \(r.verdict.rawValue)\n"
            out += "  Temp \(trimNum(wall.weather.tempC))°C, Humidity \(trimNum(wall.weather.humidity))%, Rain \(trimNum(wall.weather.rainRiskPct))%, \(wall.weather.sunWind.rawValue)\n"
            for reason in r.reasons { out += "    • \(reason)\n" }
            out += "\n"
        }
        if sections.cost {
            out += "COST ESTIMATE (\(wall.cost.currency))\n--------------\n"
            out += "  Mix: \(cur)\(fmt(wall.mixCost, 2))\n"
            out += "  Mesh: \(cur)\(fmt(wall.meshCost, 2))\n"
            out += "  Beads: \(cur)\(fmt(wall.beadsCost, 2))\n"
            out += "  Finish: \(cur)\(fmt(wall.finishCost, 2))\n"
            out += "  Labor: \(cur)\(fmt(wall.laborCost, 2))\n"
            out += "  Access: \(cur)\(fmt(wall.accessCostValue, 2))\n"
            out += "  Contingency (\(trimNum(wall.cost.contingencyPct))%): \(cur)\(fmt(wall.costContingency, 2))\n"
            out += "  TOTAL: \(cur)\(fmt(wall.costTotal, 2))\n\n"
        }
        if sections.defects && !wall.defects.isEmpty {
            out += "DEFECTS\n-------\n"
            for d in wall.defects {
                out += "  [S\(d.severity)] \(d.type.rawValue) — \(d.caption)\(d.fixAction.isEmpty ? "" : "  (fix: \(d.fixAction))")\n"
            }
            out += "\n"
        }
        if sections.signoff, let s = wall.signoff {
            out += "APPROVAL SIGNOFF\n----------------\n"
            out += "  Reviewer: \(s.reviewer)\n  Decision: \(s.decision.rawValue)\n  Comment: \(s.comment)\n\n"
        }
        out += "Generated locally by Building Coat — no account, no cloud.\n"
        return out
    }

    /// Render a clean, multi-page-safe PDF document to a temporary file URL.
    static func pdf(for wall: Wall, sections: ReportSections, units: Units) -> URL? {
        let pageW: CGFloat = 612, pageH: CGFloat = 792   // US Letter @72dpi
        let margin: CGFloat = 40
        let body = text(for: wall, sections: sections, units: units)

        let titleAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 22, weight: .heavy),
            .foregroundColor: UIColor(Palette.title)
        ]
        let bodyAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.monospacedSystemFont(ofSize: 11, weight: .regular),
            .foregroundColor: UIColor(red: 0.08, green: 0.19, blue: 0.36, alpha: 1)
        ]

        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageW, height: pageH))
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("BuildingCoat-\(wall.title.replacingOccurrences(of: " ", with: "_")).pdf")
        do {
            try renderer.writePDF(to: url) { ctx in
                ctx.beginPage()
                // header band
                UIColor(Palette.primary).setFill()
                ctx.cgContext.fill(CGRect(x: 0, y: 0, width: pageW, height: 6))
                ("Building Coat" as NSString).draw(at: CGPoint(x: margin, y: 28), withAttributes: titleAttr)

                // body, paginated by lines
                let lineH: CGFloat = 14
                var y: CGFloat = 66
                for line in body.components(separatedBy: "\n") {
                    if y > pageH - margin {
                        ctx.beginPage()
                        UIColor(Palette.primary).setFill()
                        ctx.cgContext.fill(CGRect(x: 0, y: 0, width: pageW, height: 6))
                        y = margin
                    }
                    (line as NSString).draw(
                        in: CGRect(x: margin, y: y, width: pageW - margin * 2, height: lineH),
                        withAttributes: bodyAttr)
                    y += lineH
                }
            }
            return url
        } catch {
            return nil
        }
    }
}

// MARK: - JSON backup

enum BackupWriter {
    static func exportWalls(_ walls: [Wall]) -> URL? {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted]
        guard let data = try? enc.encode(walls) else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("BuildingCoat-Backup.json")
        do { try data.write(to: url); return url } catch { return nil }
    }
}
