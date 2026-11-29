import Foundation

enum TiebaEndpoint {
    static let base = URL(string: "https://tieba.baidu.com")!
    static let appBase = URL(string: "https://c.tieba.baidu.com")!
    static let protobufBase = URL(string: "https://tiebac.baidu.com")!
    static let socialBase = URL(string: "https://tiebac.baidu.com")!

    case login
    case postingLogin
    case initNickname
    case webMyInfo
    case followedForums
    case forumPageForm
    case personalized
    case frsPage
    case pbPage
    case pbFloor
    case searchThread
    case searchUser
    case userProfile
    case userThreads
    case modifyProfile
    case deleteOwnThread
    case followUser
    case unfollowUser
    case followedUsers
    case followers
    case resolveForumID
    case forumMembership
    case followForum
    case unfollowForum
    case signForum
    case threadStoreList
    case addThreadStore
    case removeThreadStore
    case agreePost
    case webAddThread
    case webAddPost(timestamp: Int64)
    case webUploadPicture(nonce: String)
    case addPost
    case uploadPicture

    var url: URL {
        switch self {
        case .login:
            return Self.appBase.appendingPathComponent("/c/s/login")
        case .postingLogin:
            return Self.protobufBase.appendingPathComponent("/c/s/login")
        case .initNickname:
            return Self.appBase.appendingPathComponent("/c/s/initNickname")
        case .webMyInfo:
            return Self.base.appendingPathComponent("/mo/q/newmoindex")
        case .followedForums:
            return Self.appBase.appendingPathComponent("/c/f/forum/getforumlist")
        case .forumPageForm:
            return Self.appBase.appendingPathComponent("/c/f/frs/page")
        case .personalized:
            return Self.base
                .appendingPathComponent("/c/f/excellent/personalized")
                .appendingCompatQueryItems([.init(name: "cmd", value: "309264")])
        case .frsPage:
            return Self.base
                .appendingPathComponent("/c/f/frs/page")
                .appendingCompatQueryItems([.init(name: "cmd", value: "301001")])
        case .pbPage:
            return Self.base
                .appendingPathComponent("/c/f/pb/page")
                .appendingCompatQueryItems([
                    .init(name: "cmd", value: "302001"),
                    .init(name: "format", value: "protobuf")
                ])
        case .pbFloor:
            return Self.base
                .appendingPathComponent("/c/f/pb/floor")
                .appendingCompatQueryItems([
                    .init(name: "cmd", value: "302002"),
                    .init(name: "format", value: "protobuf")
                ])
        case .searchThread:
            return Self.base.appendingPathComponent("/mo/q/search/thread")
        case .searchUser:
            return Self.base.appendingPathComponent("/mo/q/search/user")
        case .userProfile:
            return Self.protobufBase
                .appendingPathComponent("/c/u/user/profile")
                .appendingCompatQueryItems([
                    .init(name: "cmd", value: "303012"),
                    .init(name: "format", value: "protobuf")
                ])
        case .userThreads:
            return Self.protobufBase
                .appendingPathComponent("/c/u/feed/userpost")
                .appendingCompatQueryItems([
                    .init(name: "cmd", value: "303002"),
                    .init(name: "format", value: "protobuf")
                ])
        case .modifyProfile:
            return Self.socialBase.appendingPathComponent("/c/c/profile/modify")
        case .deleteOwnThread:
            return Self.appBase.appendingPathComponent("/c/c/bawu/delthread")
        case .followUser:
            return Self.socialBase.appendingPathComponent("/c/c/user/follow")
        case .unfollowUser:
            return Self.socialBase.appendingPathComponent("/c/c/user/unfollow")
        case .followedUsers:
            return Self.socialBase.appendingPathComponent("/c/u/follow/followList")
        case .followers:
            return Self.socialBase.appendingPathComponent("/c/u/fans/page")
        case .resolveForumID:
            // The www host answers this path with a 301 down to plain http,
            // which the client refuses to follow; the app host serves the same
            // JSON over https.
            return Self.appBase.appendingPathComponent("/f/commit/share/fnameShareApi")
        case .forumMembership:
            return Self.socialBase.appendingPathComponent("/c/f/forum/getUserForumLevelInfo")
        case .followForum:
            return Self.socialBase.appendingPathComponent("/c/c/forum/like")
        case .unfollowForum:
            return Self.socialBase.appendingPathComponent("/c/c/forum/unfavolike")
        case .signForum:
            return Self.appBase.appendingPathComponent("/c/c/forum/sign")
        case .threadStoreList:
            return Self.appBase.appendingPathComponent("/c/u/feed/threadStoreList")
        case .addThreadStore:
            return Self.appBase.appendingPathComponent("/c/c/post/addstore")
        case .removeThreadStore:
            return Self.appBase.appendingPathComponent("/c/c/post/rmstore")
        case .agreePost:
            return Self.socialBase.appendingPathComponent("/c/c/agree/opAgree")
        case .webAddThread:
            return Self.base.appendingPathComponent("/f/commit/thread/add")
        case let .webAddPost(timestamp):
            return Self.base
                .appendingPathComponent("/mo/q/apubpost")
                .appendingCompatQueryItems([.init(name: "_t", value: String(timestamp))])
        case let .webUploadPicture(nonce):
            return Self.base
                .appendingPathComponent("/mo/q/cooluploadpic")
                .appendingCompatQueryItems([
                    .init(name: "type", value: "ajax"),
                    .init(name: "r", value: nonce)
                ])
        case .addPost:
            return Self.protobufBase
                .appendingPathComponent("/c/c/post/add")
                .appendingCompatQueryItems([.init(name: "cmd", value: "309731")])
        case .uploadPicture:
            return Self.protobufBase.appendingPathComponent("/c/s/uploadPicture")
        }
    }
}

extension URL {
    /// `appending(queryItems:)` is iOS 16 only; this keeps the same call sites
    /// working on iOS 15.
    func appendingCompatQueryItems(_ items: [URLQueryItem]) -> URL {
        guard items.isEmpty == false else { return self }
        guard var components = URLComponents(url: self, resolvingAgainstBaseURL: false) else {
            return self
        }
        var queryItems = components.queryItems ?? []
        queryItems.append(contentsOf: items)
        components.queryItems = queryItems
        return components.url ?? self
    }
}
