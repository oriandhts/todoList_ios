import SwiftUI
import SwiftData
import PhotosUI
import Charts
import CoreTransferable
import UniformTypeIdentifiers

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct ProfileHomeView: View {
    @Query private var todoItems: [Item]
    @Query private var workouts: [WorkoutRecord]
    @Query private var weights: [BodyWeightRecord]
    @Query private var meals: [MealRecord]

    @AppStorage("profileName") private var profileName = "Tuosen"
    @AppStorage("profileSignature") private var profileSignature = "记录每天，把生活练成想要的样子。"
    @AppStorage("profileAvatarData") private var profileAvatarData: Data?

    @State private var selectedPhoto: PhotosPickerItem?

    private var calendar: Calendar { AppCalendars.beijing }

    private var completedTodoCount: Int {
        todoItems.filter(\.isCompleted).count
    }

    private var activeTodoCount: Int {
        todoItems.filter { !$0.isCompleted }.count
    }

    private var thisWeekWorkoutCount: Int {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: Date()) else { return 0 }
        return workouts.filter { week.contains($0.date) }.count
    }

    private var latestWeightText: String {
        guard let latest = weights.max(by: { $0.date < $1.date }) else { return "--" }
        return String(format: "%.1f kg", latest.weight)
    }

    private var todayMealCount: Int {
        meals.filter { calendar.isDate($0.date, inSameDayAs: Date()) }.count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    profileCard
                    summaryGrid
                    preferenceCard
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }
            .background(AppColors.groupedBackground)
            .navigationTitle("我的")
        }
    }

    private var profileCard: some View {
        VStack(spacing: 16) {
            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                ProfileAvatarView(imageData: profileAvatarData)
            }
            .buttonStyle(.plain)
            .onChange(of: selectedPhoto) { _, newItem in
                guard let newItem else { return }
                Task {
                    await loadAvatar(from: newItem)
                }
            }

            VStack(spacing: 8) {
                TextField("名称", text: $profileName)
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)
                    .textFieldStyle(.plain)

                TextField("个性签名", text: $profileSignature, axis: .vertical)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2...3)
                    .textFieldStyle(.plain)
            }

            if profileAvatarData != nil {
                Button(role: .destructive) {
                    profileAvatarData = nil
                    selectedPhoto = nil
                } label: {
                    Label("移除头像", systemImage: "trash")
                }
                .font(.caption.weight(.semibold))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(18)
        .background(.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var summaryGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ProfileSummaryTile(
                title: "待办进行中",
                value: "\(activeTodoCount)",
                icon: "checklist",
                color: .teal
            )
            ProfileSummaryTile(
                title: "已完成",
                value: "\(completedTodoCount)",
                icon: "checkmark.circle.fill",
                color: .green
            )
            ProfileSummaryTile(
                title: "本周训练",
                value: "\(thisWeekWorkoutCount)",
                icon: "figure.run",
                color: .orange
            )
            ProfileSummaryTile(
                title: "当前体重",
                value: latestWeightText,
                icon: "scalemass.fill",
                color: .purple
            )
        }
    }

    private var preferenceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("今日概览")
                .font(.headline)

            ProfileInfoRow(icon: "fork.knife", title: "饮食记录", value: "\(todayMealCount)/3")
            ProfileInfoRow(icon: "calendar", title: "数据存储", value: "本机 SwiftData")
            ProfileInfoRow(icon: "photo", title: "头像与饮食图片", value: "来自系统照片选择器")
        }
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func loadAvatar(from item: PhotosPickerItem) async {
        do {
            if let pickedImage = try await item.loadTransferable(type: PickedImageData.self) {
                profileAvatarData = pickedImage.data
            }
        } catch {
            profileAvatarData = nil
        }
    }
}

#Preview("我的") {
    ProfileHomeView()
        .modelContainer(PreviewData.container)
}


struct ProfileAvatarView: View {
    let imageData: Data?

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Group {
#if canImport(UIKit)
                if let imageData, let image = UIImage(data: imageData) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    placeholder
                }
#elseif canImport(AppKit)
                if let imageData, let image = NSImage(data: imageData) {
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    placeholder
                }
#else
                placeholder
#endif
            }
            .frame(width: 104, height: 104)
            .clipShape(Circle())
            .overlay {
                Circle().stroke(.teal.opacity(0.22), lineWidth: 2)
            }

            Image(systemName: "camera.fill")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(.teal, in: Circle())
        }
    }

    private var placeholder: some View {
        Circle()
            .fill(.teal.opacity(0.12))
            .overlay {
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 58, weight: .semibold))
                    .foregroundStyle(.teal)
            }
    }
}

struct ProfileSummaryTile: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.title3.weight(.bold))
                .foregroundStyle(color)
            Text(value)
                .font(.title3.weight(.bold))
                .lineLimit(1)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(color.opacity(0.11), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct ProfileInfoRow: View {
    let icon: String
    let title: String
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.teal)
                .frame(width: 28, height: 28)
                .background(.teal.opacity(0.1), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            Text(title)
                .font(.subheadline.weight(.semibold))
            Spacer()
            Text(value)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
        }
    }
}
