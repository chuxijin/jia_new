import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:jia/app/router/app_router.dart';
import 'package:jia/features/auth/cubit/auth_cubit.dart';
import 'package:jia/features/auth/cubit/auth_state.dart';

/// 用户头像按钮 - 点击进入个人中心
class UserAvatarButton extends StatelessWidget {

  /// 创建组件
  const UserAvatarButton({
    super.key,
    this.radius = 16,
  });
  /// 头像半径，默认 16
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, authState) {
        final user = authState.user;
        final avatar = user?.avatar;
        final nickname = user?.nickname ?? user?.username ?? '';
        final firstChar = nickname.isNotEmpty ? nickname[0] : '';

        return GestureDetector(
          onTap: () => context.push(AppRoutes.account),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: CircleAvatar(
              radius: radius,
              backgroundColor: colorScheme.primaryContainer,
              backgroundImage: avatar != null ? NetworkImage(avatar) : null,
              child: avatar == null
                  ? (firstChar.isNotEmpty
                        ? Text(
                            firstChar,
                            style: TextStyle(
                              fontSize: radius * 0.875,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          )
                        : Icon(
                            Icons.person,
                            size: radius * 1.25,
                            color: colorScheme.onPrimaryContainer,
                          ))
                  : null,
            ),
          ),
        );
      },
    );
  }
}
