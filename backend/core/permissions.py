from rest_framework import permissions

CHANGING_ACTIONS = ('update', 'partial_update', 'destroy')


class OnlyCreatorChanges(permissions.BasePermission):
    def has_object_permission(self, request, view, obj):
        action = getattr(view, 'action', None)
        if action not in CHANGING_ACTIONS or obj.creator_id == request.user.id:
            return True
        deleting = action == 'destroy'
        self.message = view.creator_delete_message if deleting else view.creator_change_message
        return False
