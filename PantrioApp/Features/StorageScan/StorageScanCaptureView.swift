import PantrioCore
import PhotosUI
import SwiftUI

struct StorageScanCaptureView: View {
  @Bindable var model: StorageScanFlowModel
  @Binding var selectedPhotos: [PhotosPickerItem]
  let onCamera: () -> Void
  let onFiles: () -> Void
  let onAnalyze: () -> Void

  var body: some View {
    List {
      Section {
        PantrioHeroHeader(
          title: "Scan a Space",
          subtitle: "Photograph a pantry shelf, refrigerator drawer, or freezer section and turn visible items into reviewable inventory.",
          systemImage: "camera.viewfinder",
          tint: PantrioPalette.accent
        )
      }
      .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
      .listRowBackground(Color.clear)

      Section("Where are these items?") {
        Picker("Storage location", selection: $model.location) {
          ForEach(StorageLocation.allCases) { location in
            Label(location.displayName, systemImage: location.symbolName)
              .tag(location)
          }
        }
        .pickerStyle(.menu)
      }

      Section {
        VStack(alignment: .leading, spacing: 14) {
          Label("Photograph one shelf at a time", systemImage: "camera.metering.multispot")
            .font(.headline)
          guidanceRow(number: 1, text: "Start with one wide overview.")
          guidanceRow(number: 2, text: "Add a closer photo of each shelf and door.")
          guidanceRow(number: 3, text: "Open drawers only when you want their contents included.")
          Text("Keep labels facing the camera and avoid showing the same item in several photos when possible.")
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 6)
      } header: {
        Text("For Better Suggestions")
      } footer: {
        Text("Pantrio identifies only what appears visible. It cannot see behind packages or inside opaque containers.")
      }

      Section("Add Photos") {
        #if os(iOS)
          Button(action: onCamera) {
            sourceRow(
              title: "Take a Photo",
              subtitle: "Camera access is requested only when used",
              symbol: "camera"
            )
          }
          .disabled(!model.canAddMorePhotos)
        #endif

        PhotosPicker(
          selection: $selectedPhotos,
          maxSelectionCount: max(1, model.remainingPhotoSlots),
          matching: .images
        ) {
          sourceRow(
            title: "Choose from Photos",
            subtitle: "Select one or several shelf photos",
            symbol: "photo.on.rectangle.angled"
          )
        }
        .disabled(!model.canAddMorePhotos)

        Button(action: onFiles) {
          sourceRow(
            title: "Import Image Files",
            subtitle: "Choose multiple JPEG, HEIC, or PNG images",
            symbol: "folder"
          )
        }
        .disabled(!model.canAddMorePhotos)
      }

      Section {
        if model.photos.isEmpty {
          ContentUnavailableView(
            "No Photos Yet",
            systemImage: "refrigerator",
            description: Text("Add an overview or shelf photo to create a draft inventory.")
          )
          .frame(maxWidth: .infinity)
          .listRowBackground(Color.clear)
        } else {
          LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 132), spacing: 12)],
            alignment: .leading,
            spacing: 12
          ) {
            ForEach(model.photos) { photo in
              StorageScanPhotoThumbnail(photo: photo) {
                model.removePhoto(id: photo.id)
              }
            }
          }
          .padding(.vertical, 4)
        }
      } header: {
        HStack {
          Text("Selected Photos")
          Spacer()
          Text("\(model.photos.count)/\(StorageScanFlowModel.photoLimit)")
            .foregroundStyle(.secondary)
        }
      }

      Section {
        Label(model.intelligenceStatus.title, systemImage: intelligenceSymbol)
          .font(.headline)
        Text(model.intelligenceStatus.message)
          .font(.subheadline)
          .foregroundStyle(.secondary)
      } header: {
        Text("Recognition")
      }

      Section {
        Label("Analysis is local and review-first.", systemImage: "hand.raised")
        Label("Photos are held only for this scan and are not saved with inventory.", systemImage: "internaldrive")
        Label("No grocery image is sent to an external service.", systemImage: "network.slash")
      } header: {
        Text("Privacy")
      }

      Section {
        Button(action: onAnalyze) {
          Label(analyzeTitle, systemImage: "viewfinder")
            .font(.headline)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(model.photos.isEmpty)
        .keyboardShortcut(.defaultAction)
        .accessibilityHint("Creates editable suggestions from the selected photos.")
      } footer: {
        Text("Nothing will be added until you review and confirm the suggested items.")
      }
    }
#if os(macOS)
    .listStyle(.automatic)
#else
    .listStyle(.insetGrouped)
#endif
    .scrollContentBackground(.hidden)
    .pantrioScrollBottomClearance()
    .pantrioPageBackground()
  }

  private var analyzeTitle: String {
    let count = model.photos.count
    guard count > 0 else { return "Add Photos to Continue" }
    return "Review \(count.formatted()) \(count == 1 ? "Photo" : "Photos")"
  }

  private var intelligenceSymbol: String {
    model.intelligenceStatus.supportsSceneUnderstanding
      ? "sparkles.rectangle.stack"
      : "text.viewfinder"
  }

  private func guidanceRow(number: Int, text: String) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: 10) {
      Text(number.formatted())
        .font(.caption.bold())
        .frame(width: 24, height: 24)
        .background(.tint.opacity(0.14), in: .circle)
        .accessibilityHidden(true)
      Text(text)
        .font(.subheadline)
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel("Step \(number): \(text)")
  }

  nonisolated private func sourceRow(title: String, subtitle: String, symbol: String) -> some View {
    HStack(spacing: 14) {
      Image(systemName: symbol)
        .font(.system(size: 17, weight: .semibold))
        .foregroundStyle(PantrioPalette.accent)
        .frame(width: 38, height: 38)
        .background(PantrioPalette.accent.opacity(0.14), in: .rect(cornerRadius: 9))
      VStack(alignment: .leading, spacing: 3) {
        Text(title)
          .font(.headline)
        Text(subtitle)
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
      Spacer()
      Image(systemName: "chevron.right")
        .font(.caption.bold())
        .foregroundStyle(.tertiary)
    }
    .contentShape(.rect)
    .padding(.vertical, 4)
  }
}
