import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/features/common/presentation/custom_image_network.dart';
import 'package:denuanime/features/people/domain/entities/people_model.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:skeletonizer/skeletonizer.dart';

/*
* USAGE:
* all people view - search - card items
*/
class PersonCardSearchItem extends StatelessWidget {
  final PeopleModel peopleModel;
  final void Function() onClick;
  const PersonCardSearchItem({
    super.key,
    required this.peopleModel,
    required this.onClick,
  });

  @override
  Widget build(BuildContext context) {
    return Card.filled(
      child: InkWell(
        onTap: onClick,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            //* image
            Skeleton.replace(
              replacement: Bone.square(
                size: 80,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SizedBox(
                width: 90,
                height: 120,
                child: ClipRRect(
                  borderRadius: BorderRadiusGeometry.circular(8),
                  child: CustomImageNetwork(
                    peopleModel.images?.jpg?.image_url ?? '',
                    height: 120,
                  ),
                ),
              ),
            ),

            const SizedBox(width: 16),
            //*name
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.favorite),
                      const SizedBox(width: 6),

                      Flexible(
                        child: Text(
                          (NumberFormat.decimalPattern().format(
                            peopleModel.favorites ?? 0,
                          )).toString(),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),
                  Text(
                    peopleModel.name ?? '---',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.titleSmall?.copyWith(fontSize: 18),
                  ),
                  Text(
                    "${peopleModel.given_name ?? '---'} ${peopleModel.family_name ?? '---'}",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),

            const Padding(
              padding: EdgeInsets.all(AppSpacing.sm),
              child: Icon(Icons.keyboard_arrow_right_rounded, color: textHint),
            ),
          ],
        ),
      ),
    );
  }
}
