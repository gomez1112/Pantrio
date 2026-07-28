import PantrioCore
import SwiftUI

struct StorageScanReviewView: View {
  @Bindable var model: StorageScanFlowModel
  let remainingFreeSlots: Int?
  let onSave: () -> Void
  let onBack: () -> Void

  #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  #endif

  var body: some View {
    Group {
      if usesColumns {
        HStack(spacing: 0) {
          candidateSidebar
            .frame(minWidth: 300, idealWidth: 360, maxWidth: 430)
          Divider()
          selectedEditor
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
      } else {
        compactList
      }
    }
    .toolbar {
      ToolbarItem(placement: .cancellationAction) {
        Button("Photos", systemImage: "chevron.backward", action: onBack)
          .disabled(model.isImporting)
      }
      ToolbarItemGroup(placement: .primaryAction) {
        Button("Add Missed Item", systemImage: "plus") {
          model.addMissedItem()
        }
        .disabled(model.isImporting)

        Button(saveTitle, action: onSave)
          .disabled(!model.canImport || model.isImporting)
          .keyboardShortcut(.defaultAction)
      }
    }
    .overlay {
      if model.isImporting {
        ZStack {
          Rectangle()
            .fill(.background.opacity(0.72))
          ProgressView("Updating inventory…")
            .controlSize(.large)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Updating inventory")
      }
    }
  }

  private var usesColumns: Bool {
    #if os(macOS)
      true
    #else
      horizontalSizeClass == .regular
    #endif
  }

  private var candidateSidebar: some View {
    List(selection: $model.selectedCandidateID) {
      reviewHeader
      photoSection
      warningSections
      freeLimitSection
      candidateSection(navigationLinks: false)
    }
    .listStyle(.sidebar)
    .navigationTitle("Review Suggestions")
  }

  private var compactList: some View {
    List {
      reviewHeader
      photoSection
      warningSections
      freeLimitSection
      candidateSection(navigationLinks: true)
    }
    #if os(macOS)
      .listStyle(.inset)
    #else
      .listStyle(.insetGrouped)
    #endif
    .navigationTitle("Review Suggestions")
  }

  @ViewBuilder
  private var reviewHeader: some View {
    Section {
      VStack(alignment: .leading, spacing: 7) {
        Label(model.analysisMode?.displayName ?? "Photo review", systemImage: "checkmark.shield")
          .font(.headline)
        Text("Pantrio created a draft from visible evidence. Nothing is added until you confirm and save it.")
          .font(.subheadline)
          .foregroundStyle(.secondary)
        HStack {
          Label("\(model.selectedCandidates.count) selected", systemImage: "checkmark.circle")
          Spacer()
          Label("\(reviewNeededCount) need review", systemImage: "exclamationmark.bubble")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
      }
      .padding(.vertical, 4)
    }
  }

  @ViewBuilder
  private var photoSection: some View {
    if !model.photos.isEmpty {
      Section("Photos") {
        ScrollView(.horizontal) {
          HStack(spacing: 10) {
            ForEach(model.photos) { photo in
              StorageScanPhotoThumbnail(photo: photo)
                .frame(width: 142)
            }
          }
          .padding(.vertical, 2)
        }
        .scrollIndicators(.hidden)
      }
    }
  }

  @ViewBuilder
  private var warningSections: some View {
    if !model.warnings.isEmpty {
      Section("Before Saving") {
        ForEach(Array(model.warnings.enumerated()), id: \.offset) { _, warning in
          Label(warning, systemImage: "info.circle")
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
      }
    }
  }

  @ViewBuilder
  private var freeLimitSection: some View {
    if let remainingFreeSlots, model.selectedNewBatchCount > remainingFreeSlots {
      Section {
        Label(
          "This review contains \(model.selectedNewBatchCount.formatted()) new batches, but the free plan has room for \(remainingFreeSlots.formatted()). Saving opens the Pantrio Pro options without discarding your review.",
          systemImage: "sparkles"
        )
        .font(.subheadline)
      } header: {
        Text("Inventory Limit")
      }
    }
  }

  private func candidateSection(navigationLinks: Bool) -> some View {
    Section {
      if model.candidates.isEmpty {
        ContentUnavailableView {
          Label("No Items Suggested", systemImage: "magnifyingglass")
        } description: {
          Text("Add a missed item manually or return to capture closer photos.")
        } actions: {
          Button("Add Item Manually") { model.addMissedItem() }
        }
      } else {
        ForEach($model.candidates) { $candidate in
          if navigationLinks {
            NavigationLink {
              StorageScanCandidateEditor(candidate: $candidate)
            } label: {
              StorageScanCandidateRow(candidate: candidate)
            }
            .swipeActions(edge: .trailing) {
              Button(candidate.isSelected ? "Exclude" : "Include") {
                candidate.isSelected.toggle()
              }
              .tint(candidate.isSelected ? .orange : .green)
            }
          } else {
            Button {
              model.selectedCandidateID = candidate.id
            } label: {
              StorageScanCandidateRow(candidate: candidate)
            }
            .buttonStyle(.plain)
            .tag(candidate.id)
            .contextMenu {
              Button(candidate.isSelected ? "Exclude" : "Include") {
                candidate.isSelected.toggle()
              }
              Button("Duplicate Suggestion") {
                duplicate(candidate)
              }
            }
          }
        }
      }
    } header: {
      HStack {
        Text("Detected Items")
        Spacer()
        if !model.candidates.isEmpty {
          Menu("Selection") {
            Button("Include All") {
              for index in model.candidates.indices {
                model.candidates[index].isSelected = true
              }
            }
            Button("Exclude All") {
              for index in model.candidates.indices {
                model.candidates[index].isSelected = false
              }
            }
          }
          .font(.caption)
          .textCase(nil)
        }
      }
    }
  }

  @ViewBuilder
  private var selectedEditor: some View {
    if let id = model.selectedCandidateID,
      let index = model.candidates.firstIndex(where: { $0.id == id })
    {
      StorageScanCandidateEditor(
        candidate: $model.candidates[index],
        dismissAfterConfirmation: false
      )
      .id(id)
    } else {
      ContentUnavailableView(
        "Select an Item",
        systemImage: "list.bullet.rectangle",
        description: Text("Choose a suggestion to confirm its name, quantity, and storage details.")
      )
    }
  }

  private var reviewNeededCount: Int {
    model.selectedCandidates.filter { !$0.canImport }.count
  }

  private var exceedsFreeLimit: Bool {
    guard let remainingFreeSlots else { return false }
    return model.selectedNewBatchCount > remainingFreeSlots
  }

  private var saveTitle: String {
    if exceedsFreeLimit { return "Unlock to Save" }
    return "Save \(model.selectedCandidates.count.formatted())"
  }

  private func duplicate(_ candidate: VisualFoodCandidate) {
    let copy = VisualFoodCandidate(
      name: candidate.name,
      brand: candidate.brand,
      barcode: candidate.barcode,
      quantity: candidate.quantity,
      unit: candidate.unit,
      category: candidate.category,
      storageLocation: candidate.storageLocation,
      confidence: candidate.confidence,
      uncertaintyNote: "Duplicated during review.",
      recognizedText: candidate.recognizedText,
      sourcePhotoIDs: candidate.sourcePhotoIDs,
      source: .userAdded,
      matchedFoodItemID: candidate.matchedFoodItemID,
      isQuantityEstimated: false,
      isSelected: true,
      isReviewed: false,
      importAction: .addSeparateBatch,
      purchaseDate: candidate.purchaseDate,
      hasExpirationDate: candidate.hasExpirationDate,
      expirationDate: candidate.expirationDate,
      expirationDateKind: candidate.expirationDateKind,
      notes: candidate.notes
    )
    model.candidates.append(copy)
    model.selectedCandidateID = copy.id
  }
}
