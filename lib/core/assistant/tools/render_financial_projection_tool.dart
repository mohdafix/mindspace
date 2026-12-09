import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/core/assistant/workspace.dart';

class RenderFinancialProjectionTool implements AssistantTool {
  @override
  AssistantCapability get definition => const AssistantCapability(
        name: 'render_financial_projection',
        description: 'Renders an interactive financial projection with charts and calculators. Use this when the user asks to see a loan breakdown, financial projection, reducing balance impact, or anything that requires a detailed interactive graphical output.',
        category: ToolCategory.read,
        inputSchema: {
          'type': 'object',
          'properties': {
            'title': {
              'type': 'string',
              'description': 'The title of the projection.'
            },
            'loanAmount': {
              'type': 'number'
            },
            'interestRate': {
              'type': 'number'
            },
            'years': {
              'type': 'integer'
            },
            'explanation': {
              'type': 'string',
              'description': 'Brief text explanation of the projection.'
            }
          },
          'required': ['title', 'loanAmount', 'interestRate', 'years', 'explanation'],
        },
      );

  @override
  Future<ToolResult> execute(String userId, Map<String, dynamic> arguments) async {
    final title = arguments['title'] as String;
    final loanAmount = (arguments['loanAmount'] as num).toDouble();
    final interestRate = (arguments['interestRate'] as num).toDouble();
    final years = (arguments['years'] as num).toInt();
    final explanation = arguments['explanation'] as String;
    
    // Calculate simple data points for the chart
    final List<num> balancePoints = [];
    final List<num> principalPaidPoints = [];
    final List<num> interestPaidPoints = [];
    final List<String> labels = [];
    
    final monthlyRate = (interestRate / 100) / 12;
    final monthlyPayment = (loanAmount * monthlyRate) / (1 - (1 / (1 + monthlyRate)));
    
    double balance = loanAmount;
    double totalPrincipal = 0;
    double totalInterest = 0;
    
    for (int i = 0; i <= years; i++) {
      labels.add('Year $i');
      balancePoints.add(balance);
      principalPaidPoints.add(totalPrincipal);
      interestPaidPoints.add(totalInterest);
      
      // Fast forward 12 months
      for (int m = 0; m < 12; m++) {
        if (balance <= 0) break;
        final interest = balance * monthlyRate;
        final principal = monthlyPayment - interest;
        balance -= principal;
        totalPrincipal += principal;
        totalInterest += interest;
      }
    }
    
    // We pass this data back to the composer via ToolSuccess
    return ToolSuccess(
      entityType: 'financial_projection',
      message: explanation,
      data: {
        'title': title,
        'labels': labels,
        'balance': balancePoints,
        'principal': principalPaidPoints,
        'interest': interestPaidPoints,
        'loanAmount': loanAmount,
        'interestRate': interestRate,
        'years': years,
      }
    );
  }
}
