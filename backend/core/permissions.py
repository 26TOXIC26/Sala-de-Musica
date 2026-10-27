from rest_framework import permissions

# The calls of a viewset (`ModelViewSet`) that change or delete the object itself.
CHANGING_ACTIONS = ('update', 'partial_update', 'destroy')


class OnlyCreatorChanges(permissions.BasePermission):
    """
    Anybody who can *see* an object may read it, but **only its creator may change or delete it**
    (`PUT`, `PATCH`, `DELETE`; gap G1).

    - The rule is for those three calls only. The other calls of a viewset (`members`, `invite`,
      `queue`...) have their own rules and their own sentences, and they are not touched.
    - It runs after the object is found, so somebody who cannot see a private object still gets a
      404 (the answer does not tell that it exists), and the others get a 403.
    - The sentence of the refusal is the one that the view gives in `creator_change_message` and
      `creator_delete_message`, for example *Only the playlist creator can change this playlist.*
    """

    def has_object_permission(self, request, view, obj):
        action = getattr(view, 'action', None)
        if action not in CHANGING_ACTIONS or obj.creator_id == request.user.id:
            return True
        deleting = action == 'destroy'
        self.message = view.creator_delete_message if deleting else view.creator_change_message
        return False
