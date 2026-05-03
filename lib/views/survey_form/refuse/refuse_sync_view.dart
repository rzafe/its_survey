
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';

import '../../../bloc/post_bloc/post_bloc.dart';
import '../../../data/model/_model.dart';
import '../../../utilities/_utils.dart';
import '../../widgets/_widget.dart';
import '../../widgets/appbar/_appbar.dart';
import '../../widgets/placeholder/_placeholder.dart';

class RefuseSyncView extends StatefulWidget {
  const RefuseSyncView({
    super.key,
    required this.credentialId,
  });

  final String credentialId;

  @override
  State<RefuseSyncView> createState() => _RefuseSyncViewState();
}

class _RefuseSyncViewState extends State<RefuseSyncView> {
  final PostBloc _postBloc = PostBloc();

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    _postBloc.add(FetchSyncRefuseByUserEvent(
      credentialId: widget.credentialId,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, result) async {
        if (didPop) return;
      },
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          backgroundColor: premiumSurface,
          appBar: appBarWidget(
            context,
            title: 'All Sync Refuse',
            textColor: Colors.white,
            iconColor: Colors.white,
            backgroundColor: primaryColor,
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: Center(
                child: BlocBuilder<PostBloc, PostState>(
                  bloc: _postBloc,
                  builder: (context, state) {
                    if (state is FetchLoadingState) {
                      return LoadingCircularProgress();
                    }

                    if (state is PostInternetErrorState ||
                        state is PostSeverErrorState ||
                        state is FetchSyncRefuseErrorState) {
                      String message;
                      if (state is PostInternetErrorState) {
                        message = 'No internet';
                      } else if (state is PostSeverErrorState) {
                        message = Common.serverError;
                      } else {
                        message = Common.somethingWrong;
                      }

                      return PlaceholderMessage(
                        message: message,
                        margin: EdgeInsets.all(16),
                      );
                    }

                    if (state is FetchSyncRefuseSuccessState) {
                      final list = (state.apiResult.result as List?)
                          ?.map((e) => SyncRefuse.fromJson(e as Map<String, dynamic>))
                          .toList() ??
                          [];

                      if (list.isEmpty) {
                        return PlaceholderMessage(
                          message: 'No Data',
                          margin: EdgeInsets.all(16),
                        );
                      }

                      return ListView.separated(
                        itemCount: list.length,
                        separatorBuilder: (_, index) => Gap(10),
                        itemBuilder: (context, index) {
                          SyncRefuse item = list[index];

                          return Container(
                            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CustomText(
                                  title: '${index + 1}',
                                ),
                                CustomItemInfo(
                                  title: 'Type of Survey Status',
                                  info: item.refuse?.surveyStatus ?? '-',
                                  titleFontWeight: FontWeight.w500,
                                  showColon: true,
                                  infoAlignment: Alignment.centerLeft,
                                  infoTextAlign: TextAlign.left,
                                  margin: EdgeInsets.only(top: 5),
                                ),
                                CustomItemInfo(
                                  title: 'Other Type',
                                  info: item.refuse?.surveyStatusOthers ?? '-',
                                  titleFontWeight: FontWeight.w500,
                                  showColon: true,
                                  infoAlignment: Alignment.centerLeft,
                                  infoTextAlign: TextAlign.left,
                                  visible: item.refuse?.surveyStatusOthers?.isNotEmpty ?? false,
                                  margin: EdgeInsets.only(top: 5),
                                ),
                                CustomItemInfo(
                                  title: 'Remarks',
                                  info: (item.refuse?.remarks?.toString().isNotEmpty ?? false)
                                      ? item.refuse!.remarks.toString()
                                      : '-',
                                  titleFontWeight: FontWeight.w500,
                                  showColon: true,
                                  infoAlignment: Alignment.centerLeft,
                                  infoTextAlign: TextAlign.left,
                                  margin: EdgeInsets.only(top: 5),
                                ),
                                CustomItemInfo(
                                  title: 'Date',
                                  info: formatDateWithTime(
                                    parseDateByString(item.refuse?.dateCreated)
                                  ),
                                  titleFontWeight: FontWeight.w500,
                                  showColon: true,
                                  infoAlignment: Alignment.centerLeft,
                                  infoTextAlign: TextAlign.left,
                                  margin: EdgeInsets.only(top: 5),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    }

                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
